require "test_helper"

class DestinationExtractorTest < ActiveSupport::TestCase
  test "extracts destination after en" do
    assert_equal "Oaxaca", DestinationExtractor.call("5 días en Oaxaca, presupuesto de $16000 MXN")
  end

  test "extracts destination after a" do
    assert_equal "Puebla",
                 DestinationExtractor.call("Planear un viaje de 3 días a Puebla con presupuesto de $8000 MXN")
  end

  test "extracts multi-word destinations" do
    assert_equal "Ciudad de México", DestinationExtractor.call("Quiero viajar a Ciudad de México por 5 días")
    assert_equal "San Cristóbal de las Casas", DestinationExtractor.call("en San Cristóbal de las Casas, Chiapas")
    assert_equal "Playa del Carmen", DestinationExtractor.call("Quiero ir a Playa del Carmen")
    assert_equal "San Miguel de Allende", DestinationExtractor.call("a San Miguel de Allende")
  end

  test "drops a lowercase leading article" do
    assert_equal "Ciudad de México", DestinationExtractor.call("en la Ciudad de México")
  end

  test "keeps an uppercase leading article" do
    assert_equal "La Paz", DestinationExtractor.call("a La Paz")
  end

  test "stops before a following lowercase word" do
    assert_equal "Oaxaca", DestinationExtractor.call("Quiero ir a Oaxaca con presupuesto de $5000")
  end

  test "ignores numbers and lowercase places" do
    assert_nil DestinationExtractor.call("3 días en 2026 con presupuesto de $8000")
    assert_nil DestinationExtractor.call("en la playa")
  end

  test "ignores capitalized months and days" do
    assert_nil DestinationExtractor.call("Quiero viajar en Diciembre")
    assert_nil DestinationExtractor.call("en Día 2")
  end

  test "returns nil for blank text" do
    assert_nil DestinationExtractor.call(nil)
    assert_nil DestinationExtractor.call("")
  end

  test "catalog includes the 31 states, their capitals, five beaches and Mexico City" do
    assert_equal 31, DestinationExtractor::STATES.size
    assert_equal 31, DestinationExtractor::CAPITALS.size
    assert_equal 5, DestinationExtractor::BEACHES.size
    assert_includes DestinationExtractor::OTHER_DESTINATIONS, "Ciudad de México"
    assert_equal DestinationExtractor::KNOWN_DESTINATIONS.uniq.size,
                 DestinationExtractor::KNOWN_DESTINATIONS.size

    (DestinationExtractor::STATES + DestinationExtractor::CAPITALS + DestinationExtractor::BEACHES).each do |destination|
      assert_includes DestinationExtractor::KNOWN_DESTINATIONS, destination
    end
  end

  test "recognizes known destinations in lowercase or without a preposition" do
    assert_equal "Oaxaca", DestinationExtractor.call("quiero visitar oaxaca")
    assert_equal "Tulum", DestinationExtractor.call("Quiero conocer Tulum")
    assert_equal "Mérida", DestinationExtractor.call("quiero ir a merida")
    assert_equal "Playa del Carmen", DestinationExtractor.call("quiero conocer playa del carmen")
    assert_equal "Baja California Sur", DestinationExtractor.call("viajo a baja california sur")
    assert_equal "CDMX", DestinationExtractor.call("viaje a cdmx")
  end

  test "known destinations do not override the preposition context" do
    assert_equal "Puebla", DestinationExtractor.call("Salgo de Oaxaca y llego a Puebla")
  end
end
