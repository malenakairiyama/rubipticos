require "test_helper"

class PlayersControllerTest < ActionDispatch::IntegrationTest
  test "la pantalla de elegir nombre es pública y está en /elegir-nombre" do
    get new_player_path

    assert_equal "/elegir-nombre", new_player_path
    assert_response :success
    assert_select "h1", "Elegí tu nombre"
    assert_select "input[name='player[name]'][maxlength='20']"
  end

  test "el form no usa validación nativa del navegador: los mensajes salen del servidor" do
    get new_player_path

    assert_select "form[novalidate]"
    assert_select "input#player_name[maxlength='20']"
    assert_select "input#player_name[required]", count: 0
    assert_select "input#player_name[minlength]", count: 0
    assert_select "input#player_name[aria-invalid]", count: 0
  end

  test "crear jugador: 303, cookie firmada httponly y la base no guarda el token en crudo" do
    assert_difference -> { Player.count }, 1 do
      post players_path, params: { player: { name: "Malena" } }
    end

    assert_response :see_other
    assert_redirected_to root_path

    set_cookie = Array(response.headers["Set-Cookie"]).join("\n")
    assert_match(/player_token=/, set_cookie)
    assert_match(/httponly/i, set_cookie)
    assert_match(/samesite=lax/i, set_cookie)

    token = cookie_jar.signed[:player_token]
    player = Player.find_by!(name_key: "malena")
    assert_equal Digest::SHA256.hexdigest(token), player.token_digest
    assert_not_includes player.attributes.values.map(&:to_s), token

    follow_redirect!
    assert_select ".alert-success", /¡Hola, Malena!/
  end

  test "segunda visita: reconoce al jugador y no le vuelve a pedir nombre" do
    post players_path, params: { player: { name: "Malena" } }

    get new_player_path
    assert_response :see_other
    assert_redirected_to root_path

    follow_redirect!
    assert_select "#current-player", "Hola, Malena"
  end

  test "con cookie de un jugador existente, el POST tampoco crea otro" do
    sign_in_as_player(:pedrito)

    assert_no_difference -> { Player.count } do
      post players_path, params: { player: { name: "Otro" } }
    end
    assert_redirected_to root_path
  end

  test "nombre tomado: 422 con el error y la sugerencia" do
    post players_path, params: { player: { name: "PEDRITO" } }

    assert_response :unprocessable_entity
    # Sin wrapper de ActionView: si .invalid-feedback no es hermano de input.is-invalid,
    # Bootstrap lo deja oculto (D18).
    assert_select ".field_with_errors", count: 0
    assert_select "input#player_name.is-invalid[aria-invalid='true'][aria-describedby~='name-error'] + .invalid-feedback#name-error",
                  "Ese nombre ya está en uso."
    # La variante parte del nombre tal como lo escribió el jugador.
    assert_select "#name-suggestion strong", "PEDRITO_2"
    assert_select "#name-suggestion button[type=button][data-action='suggestion#use'][data-suggestion-name-param='PEDRITO_2']"
  end

  test "nombre inválido: 422 sin sugerencia" do
    post players_path, params: { player: { name: "Al" } }

    assert_response :unprocessable_entity
    assert_select ".field_with_errors", count: 0
    assert_select "input#player_name.is-invalid + .invalid-feedback#name-error",
                  "El nombre tiene que tener entre 3 y 20 caracteres."
    assert_select "#name-suggestion", count: 0
  end

  test "carrera (RecordNotUnique): 422 como nombre tomado, nunca 500" do
    with_name_race("Carrera") do
      post players_path, params: { player: { name: "Carrera" } }
    end

    assert_response :unprocessable_entity
    assert_select ".invalid-feedback", "Ese nombre ya está en uso."
    assert_empty cookies[:player_token].to_s
  end

  test "sin el parámetro player responde 400" do
    post players_path, params: { name: "Malena" }

    assert_response :bad_request
  end

  test "cookie con firma inválida: se trata como visitante y se borra" do
    cookies[:player_token] = "token-de-pedrito"

    get new_player_path

    assert_response :success
    assert_empty cookies[:player_token].to_s
  end

  test "cookie de un jugador inexistente: se borra y muestra el formulario" do
    set_signed_player_cookie("token-que-no-existe")

    get new_player_path

    assert_response :success
    assert_select "a", "Elegir nombre"
    assert_empty cookies[:player_token].to_s
  end

  private

  def cookie_jar
    ActionDispatch::Cookies::CookieJar.build(request, cookies.to_hash)
  end
end
