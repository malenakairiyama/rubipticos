require "test_helper"

# require_player lo va a usar la H20; acá se prueba con un controlador de prueba.
class RequirePlayerTest < ActionDispatch::IntegrationTest
  class ProtectedController < ApplicationController
    allow_unauthenticated_access
    before_action :require_player

    def show
      render plain: "Jugando como #{current_player.name}"
    end
  end

  test "sin jugador: redirige a elegir nombre y después vuelve a la ruta original" do
    with_protected_route do
      get "/zona-de-prueba?dificultad=facil"
      assert_response :see_other
      assert_redirected_to new_player_path

      post players_path, params: { player: { name: "Malena" } }
      assert_redirected_to "/zona-de-prueba?dificultad=facil"

      follow_redirect!
      assert_equal "Jugando como Malena", response.body
    end
  end

  test "la URL de vuelta se usa una sola vez" do
    with_protected_route do
      get "/zona-de-prueba"
      post players_path, params: { player: { name: "Malena" } }

      assert_nil session[:player_return_to]
    end
  end

  test "con jugador: deja pasar" do
    with_protected_route do
      sign_in_as_player(:pedrito)
      get "/zona-de-prueba"

      assert_response :success
      assert_equal "Jugando como Pedrito", response.body
    end
  end

  test "solo acepta rutas internas como URL de vuelta" do
    controller = ProtectedController.new

    assert controller.send(:internal_path?, "/zona-de-prueba?dificultad=facil")
    [ "//evil.example/x", "/\\evil.example", "https://evil.example", "", nil ].each do |path|
      assert_not controller.send(:internal_path?, path), path.inspect
    end
  end

  private

  def with_protected_route(&)
    with_routing do |set|
      set.draw do
        get "zona-de-prueba", to: "require_player_test/protected#show"
        get "*path/zona-de-prueba", to: "require_player_test/protected#show"
        get "elegir-nombre", to: "players#new", as: :new_player
        post "elegir-nombre", to: "players#create", as: :players
        get "como-se-juega", to: "pages#how_to_play", as: :how_to_play
        root "home#index"
      end
      yield
    end
  end
end
