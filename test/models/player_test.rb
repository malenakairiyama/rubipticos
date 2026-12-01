require "test_helper"

class PlayerTest < ActiveSupport::TestCase
  test "name_key es NFC + downcase" do
    player = Player.new(name: "ÑANDÚ".unicode_normalize(:nfd), token_digest: "x")
    player.validate

    assert_equal "ñandú", player.name_key
    assert player.name_key.unicode_normalized?(:nfc)
  end

  test "normalizes guarda el nombre en NFC y sin espacios en los bordes" do
    player = Player.new(name: "  Peña  ".unicode_normalize(:nfd))

    assert_equal "Peña", player.name
  end

  test "defensa: rechaza espacios en los bordes aunque se saltee normalizes" do
    # instantiate deserializa sin pasar por normalizes (como un registro leído de la base).
    player = Player.instantiate("name" => " Pedro", "token_digest" => "x", "current_streak" => 0, "best_streak" => 0)

    assert_not player.valid?
    assert_includes player.errors[:name], "El nombre no puede empezar ni terminar con espacios."
  end

  test "digest_token es el SHA256 en hexadecimal" do
    assert_equal Digest::SHA256.hexdigest("abc"), Player.digest_token("abc")
    assert_equal players(:pedrito), Player.from_token(PlayerTestHelper::TOKENS[:pedrito])
    assert_nil Player.from_token(nil)
  end
end
