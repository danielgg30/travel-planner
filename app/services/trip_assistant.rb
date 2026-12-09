class TripAssistant
  def initialize(chat)
    @chat = chat
  end

  # Respuesta de prueba. En el paso 5 se reemplaza por la llamada a la IA.
  def reply
    <<~TEXT
      Opción 1: Escapada cultural (aprox. $750 USD)
      Día 1: Llegada y paseo por el centro histórico.
      Día 2: Museos y comida local.
      Día 3: Excursión a un pueblo cercano.

      Opción 2: Aventura al aire libre (aprox. $900 USD)
      Día 1: Llegada y mirador al atardecer.
      Día 2: Caminata guiada.
      Día 3: Día libre y mercado artesanal.

      Opción 3: Viaje económico (aprox. $550 USD)
      Día 1: Llegada y recorrido a pie.
      Día 2: Plazas, parques y comida callejera.
      Día 3: Visita gratuita a un sitio emblemático.

      Los costos son estimaciones y pueden cambiar. Verifícalos antes de reservar.
    TEXT
  end
end
