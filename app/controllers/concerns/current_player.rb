# Identifica al jugador por la cookie firmada player_token (sin cuenta ni login).
module CurrentPlayer
  extend ActiveSupport::Concern

  COOKIE = :player_token
  RETURN_TO = :player_return_to

  included do
    helper_method :current_player
  end

  private

  def current_player
    return @current_player if defined?(@current_player)

    @current_player = find_player_by_cookie
  end

  # before_action para las pantallas que necesitan jugador (la usa la H20).
  def require_player
    return if current_player

    session[RETURN_TO] = request.fullpath if request.get? && internal_path?(request.fullpath)
    redirect_to new_player_path, status: :see_other
  end

  # Se lee una sola vez: después del primer uso, la URL de vuelta se descarta.
  def safe_return_path
    path = session.delete(RETURN_TO)
    path if internal_path?(path)
  end

  def internal_path?(path)
    path.is_a?(String) && path.start_with?("/") && !path.start_with?("//") && !path.include?("\\")
  end

  # Una cookie con firma inválida o que apunta a un jugador inexistente se borra.
  def find_player_by_cookie
    return if cookies[COOKIE].blank?

    Player.from_token(cookies.signed[COOKIE]).tap do |player|
      cookies.delete(COOKIE) unless player
    end
  end
end
