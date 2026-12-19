require "test_helper"

class MessageParsingTest < ActiveSupport::TestCase
  def assistant_message(content)
    Message.new(role: "assistant", content: content)
  end

  def user_message(content)
    Message.new(role: "user", content: content)
  end

  test "trip_options returns empty for non-assistant messages" do
    assert_equal [], user_message("Hola").trip_options
  end

  test "trip_options returns empty when there are no options" do
    assert_equal [], assistant_message("Esto no es un plan de viaje.").trip_options
  end

  test "trip_options parses three options with cost and itinerary" do
    content = <<~CONTENT
      Opción 1: Playa del Carmen (aprox. $8000 MXN)
      Día 1: Llegada y check-in.
      Día 2: Visita a las ruinas de Tulum.

      Opción 2: Oaxaca (aprox. $6500 MXN)
      Día 1: Centro histórico y mercados.
      Día 2: Monte Albán y mezcal.

      Opción 3: Puebla (aprox. $5000 MXN)
      Día 1: Zócalo y catedral.
      Día 2: Cholula y sus iglesias.

      Los costos son estimaciones y pueden cambiar. Verifícalos antes de reservar.
    CONTENT

    options = assistant_message(content).trip_options

    assert_equal 3, options.size

    assert_equal "Playa del Carmen", options[0].title
    assert_equal "8000", options[0].cost
    assert_includes options[0].itinerary, "Día 1"

    assert_equal "Oaxaca", options[1].title
    assert_equal "6500", options[1].cost

    assert_equal "Puebla", options[2].title
    assert_equal "5000", options[2].cost
  end

  test "trip_options parses options without cost" do
    content = <<~CONTENT
      Opción 1: Plan sencillo
      Día 1: Actividad del día uno.

      Opción 2: Plan medio
      Día 1: Actividad del día uno.

      Opción 3: Plan completo
      Día 1: Actividad del día uno.

      Los costos son estimaciones y pueden cambiar. Verifícalos antes de reservar.
    CONTENT

    options = assistant_message(content).trip_options

    assert_equal 3, options.size
    assert_nil options[0].cost
    assert_nil options[1].cost
    assert_nil options[2].cost
  end

  test "trip_options ignores markdown formatting in headers" do
    content = <<~CONTENT
      **Opción 1: Con asteriscos (aprox. $1000 MXN)**
      Día 1: Actividad.

      Opción 2: Sin formato (aprox. $2000 MXN)
      Día 1: Actividad.

      Opción 3: # Con numeral (aprox. $3000 MXN)
      Día 1: Actividad.

      Los costos son estimaciones y pueden cambiar. Verifícalos antes de reservar.
    CONTENT

    options = assistant_message(content).trip_options

    assert_equal 3, options.size
    assert_equal "Con asteriscos", options[0].title
    assert_equal "Sin formato", options[1].title
    assert_equal "Con numeral", options[2].title
  end

  test "trip_options strips the disclaimer from the last itinerary" do
    content = <<~CONTENT
      Opción 1: Única opción (aprox. $100 MXN)
      Día 1: Actividad.
      Los costos son estimaciones y pueden cambiar. Verifícalos antes de reservar.
    CONTENT

    options = assistant_message(content).trip_options

    assert_equal 1, options.size
    refute_includes options[0].itinerary, "Los costos son estimaciones"
  end
end
