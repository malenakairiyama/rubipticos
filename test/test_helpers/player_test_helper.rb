module PlayerTestHelper
  TOKENS = { pedrito: "token-de-pedrito" }.freeze

  # Simula la carrera: otro request ya guardó el mismo nombre, pero la validación
  # de unicidad no lo vio (se borra su error), así el INSERT choca contra el índice
  # único real. La fila rival se inserta antes del save: si se insertara dentro
  # de su transacción, el rollback la borraría.
  #
  # Ojo: modifica la clase Player (callback global mientras dura el bloque). Es seguro
  # solo porque los tests en paralelo corren en procesos separados (parallelize con
  # fork); si se pasara a threads, otro test podría ver el callback y habría que cambiarlo.
  def with_name_race(name)
    Player.insert!({ name:, name_key: Player.name_key_for(name), token_digest: SecureRandom.hex(32) })
    # Va al final de los :validate (después del validador de unicidad) y antes de que
    # valid? mire errors.empty?. Un after_validation llegaría tarde.
    racer = ->(player) { player.errors.delete(:name_key) }
    Player.set_callback(:validate, racer)
    yield
  ensure
    Player.skip_callback(:validate, racer) if racer
  end
end

module PlayerCookieTestHelper
  def sign_in_as_player(player_key)
    set_signed_player_cookie(PlayerTestHelper::TOKENS.fetch(player_key))
  end

  def set_signed_player_cookie(token)
    ActionDispatch::TestRequest.create.cookie_jar.tap do |cookie_jar|
      cookie_jar.signed[:player_token] = token
      cookies["player_token"] = cookie_jar[:player_token]
    end
  end
end

ActiveSupport.on_load(:active_support_test_case) do
  include PlayerTestHelper
end

ActiveSupport.on_load(:action_dispatch_integration_test) do
  include PlayerCookieTestHelper
end
