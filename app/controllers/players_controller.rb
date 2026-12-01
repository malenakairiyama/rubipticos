# Elegir nombre en la primera visita (H07). Es el único lugar que escribe la cookie del jugador.
class PlayersController < ApplicationController
  allow_unauthenticated_access
  before_action :redirect_if_player

  rate_limit to: 10, within: 3.minutes, only: :create, with: -> {
    redirect_to new_player_path, alert: "Demasiados intentos. Probá de nuevo en unos minutos.", status: :see_other
  }

  def new
    @player = Player.new
  end

  def create
    result = Players::Create.call(name: params.expect(player: [ :name ])[:name])

    if result.success?
      cookies.permanent.signed[CurrentPlayer::COOKIE] = {
        value: result.token, httponly: true, same_site: :lax, secure: Rails.env.production?
      }
      redirect_to safe_return_path || root_path, notice: "¡Hola, #{result.player.name}!", status: :see_other
    else
      @player = result.player
      @suggestion = result.suggestion
      render :new, status: :unprocessable_entity
    end
  end

  private

  def redirect_if_player
    redirect_to root_path, status: :see_other if current_player
  end
end
