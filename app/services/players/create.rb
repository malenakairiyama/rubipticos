module Players
  # Crea un jugador con el nombre elegido y un token aleatorio.
  # Devuelve el token en crudo para que el controlador lo guarde en la cookie;
  # la base guarda solo su SHA256.
  class Create
    TOKEN_BYTES = 32
    SUGGESTION_BATCH = 20

    Result = Data.define(:player, :token, :suggestion) do
      def success? = player.persisted?
      def errors = player.errors
    end

    def self.call(name:) = new(name:).call

    def initialize(name:)
      @name = name.to_s
    end

    def call
      token = SecureRandom.urlsafe_base64(TOKEN_BYTES)
      player = Player.new(name: @name, token_digest: Player.digest_token(token))

      if player.save
        Result.new(player:, token:, suggestion: nil)
      else
        failure(player)
      end
    rescue ActiveRecord::RecordNotUnique
      # Carrera: otro request guardó el mismo nombre entre la validación y el INSERT.
      raise unless Player.exists?(name_key: player.name_key)

      player.errors.add(:name_key, :taken, message: "Ese nombre ya está en uso.")
      failure(player)
    end

    private

    def failure(player)
      taken = player.errors.of_kind?(:name_key, :taken)
      move_name_key_errors(player, taken)
      Result.new(player:, token: nil, suggestion: (suggestion_for(player.name) if taken))
    end

    # El formulario solo muestra :name; el único error de name_key que le importa al jugador es "tomado".
    def move_name_key_errors(player, taken)
      message = player.errors.where(:name_key, :taken).first&.message
      player.errors.delete(:name_key)
      player.errors.add(:name, :taken, message:) if taken
    end

    # Primera variante libre "<base>_<n>" con n desde 2, sin pasar de 20 caracteres.
    def suggestion_for(name)
      (2..).each_slice(SUGGESTION_BATCH) do |numbers|
        candidates = numbers.map { |n| variant(name, n) }
        used = Player.where(name_key: candidates.map { |c| Player.name_key_for(c) }).pluck(:name_key).to_set
        free = candidates.find { |c| used.exclude?(Player.name_key_for(c)) }
        return free if free
      end
    end

    def variant(name, number)
      suffix = "_#{number}"
      "#{name[0, 20 - suffix.length].rstrip}#{suffix}"
    end
  end
end
