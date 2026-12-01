require "test_helper"

module Players
  class CreateTest < ActiveSupport::TestCase
    test "nombre válido: crea el jugador y la base guarda solo el SHA256 del token" do
      result = Create.call(name: "Malena")

      assert result.success?
      assert_equal "Malena", result.player.name
      assert_equal "malena", result.player.name_key
      assert result.token.present?
      assert_equal Digest::SHA256.hexdigest(result.token), result.player.token_digest
      assert_not Player.where(token_digest: result.token).exists?
      assert_nil result.suggestion
    end

    test "cada jugador recibe un token distinto" do
      tokens = [ Create.call(name: "Uno_1").token, Create.call(name: "Dos_2").token ]

      assert_equal 2, tokens.uniq.size
    end

    test "acepta 3 y 20 caracteres" do
      assert Create.call(name: "Ana").success?
      assert Create.call(name: "a" * 20).success?
    end

    test "rechaza 2 y 21 caracteres" do
      [ "Al", "a" * 21 ].each do |name|
        result = Create.call(name:)

        assert_not result.success?, name
        assert_includes result.errors[:name], "El nombre tiene que tener entre 3 y 20 caracteres."
        assert_nil result.token
      end
    end

    test "saca los espacios de los bordes y cuenta el largo sin ellos" do
      result = Create.call(name: "  Pedro  ")

      assert result.success?
      assert_equal "Pedro", result.player.name
      assert_not Create.call(name: "  Al  ").success?
    end

    test "un nombre vacío o solo con espacios no pasa" do
      [ "", "     " ].each do |name|
        result = Create.call(name:)

        assert_not result.success?
        assert_equal [ "El nombre no puede estar vacío." ], result.errors[:name]
      end
    end

    test "los espacios internos se permiten" do
      assert Create.call(name: "Juan Pablo").success?
    end

    test "único sin distinguir mayúsculas" do
      result = Create.call(name: "PEDRITO")

      assert_not result.success?
      assert_includes result.errors[:name], "Ese nombre ya está en uso."
    end

    test "Ñ y tildes: mayúsculas y minúsculas chocan" do
      assert Create.call(name: "ñandú").success?

      assert_not Create.call(name: "ÑANDÚ").success?
    end

    test "Ñ y tildes: la forma descompuesta (NFD) choca con la compuesta (NFC)" do
      assert Create.call(name: "Ñandú").success?
      nfd = "Ñandú".unicode_normalize(:nfd)

      assert_not Create.call(name: nfd).success?
    end

    test "Ñ y tildes: se guardan tal cual en NFC" do
      result = Create.call(name: "Peña".unicode_normalize(:nfd))

      assert result.success?
      assert_equal "Peña", result.player.name
      assert_equal 4, result.player.name.length
    end

    test "nombre tomado: sugiere una variante libre" do
      result = Create.call(name: "Pedrito")

      assert_not result.success?
      assert_equal "Pedrito_2", result.suggestion
    end

    test "si la primera variante también está tomada, sugiere la siguiente" do
      Create.call(name: "Pedrito_2")

      assert_equal "pedrito_3", Create.call(name: "pedrito").suggestion
    end

    test "la sugerencia ignora mayúsculas al ver si está libre" do
      Create.call(name: "PEDRITO_2")

      assert_equal "Pedrito_3", Create.call(name: "Pedrito").suggestion
    end

    test "la sugerencia no supera 20 caracteres" do
      name = "a" * 20
      Create.call(name:)

      suggestion = Create.call(name:).suggestion

      assert_equal "#{"a" * 18}_2", suggestion
      assert Create.call(name: suggestion).success?
    end

    test "la sugerencia no termina en espacio al recortar" do
      name = "#{"a" * 17} bc"
      Create.call(name:)

      assert_equal "#{"a" * 17}_2", Create.call(name:).suggestion
    end

    test "un nombre inválido no trae sugerencia" do
      assert_nil Create.call(name: "Al").suggestion
    end

    test "carrera (RecordNotUnique) se informa como nombre tomado, con sugerencia" do
      result = with_name_race("Carrera") { Create.call(name: "Carrera") }

      assert_not result.success?
      assert_includes result.errors[:name], "Ese nombre ya está en uso."
      assert_equal "Carrera_2", result.suggestion
      assert_equal 1, Player.where(name_key: "carrera").count
    end
  end
end
