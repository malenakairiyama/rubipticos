class Player < ApplicationRecord
  has_many :attempts, dependent: :restrict_with_error
  has_many :cryptics, through: :attempts

  scope :visible, -> { where(blocked_at: nil) }

  # NFC para que «Ñ» compuesta y «N + tilde combinada» sean lo mismo y cuenten igual
  # en length (Ruby y el CHECK de SQLite cuentan code points).
  normalizes :name, with: ->(name) { name.strip.unicode_normalize(:nfc) }

  # name_key se calcula en Ruby: downcase Unicode (unifica Ñ/ñ y vocales con tilde).
  before_validation { self.name_key = self.class.name_key_for(name) }

  validates :name, presence: { message: "El nombre no puede estar vacío." }
  validates :name, length: { in: 3..20, message: "El nombre tiene que tener entre 3 y 20 caracteres." }, allow_blank: true
  validate :name_without_surrounding_spaces
  validates :name_key, presence: true, uniqueness: { message: "Ese nombre ya está en uso." }
  validates :token_digest, presence: true, uniqueness: true
  validates :current_streak, :best_streak, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  def self.name_key_for(name)
    name&.unicode_normalize(:nfc)&.downcase
  end

  # La base guarda solo el SHA256 del token; el token en crudo vive en la cookie.
  def self.digest_token(token)
    Digest::SHA256.hexdigest(token)
  end

  def self.from_token(token)
    find_by(token_digest: digest_token(token)) if token.present?
  end

  private

  # Defensa: normalizes ya hace strip, pero el CHECK name = trim(name) sigue valiendo
  # si alguien asigna el atributo salteando la normalización.
  def name_without_surrounding_spaces
    errors.add(:name, :surrounding_spaces, message: "El nombre no puede empezar ni terminar con espacios.") if name && name != name.strip
  end
end
