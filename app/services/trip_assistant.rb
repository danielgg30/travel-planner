class TripAssistant
  class Error < StandardError; end

  MODEL = ENV.fetch("GEMINI_MODEL", "gemini-4-hydrogen")

  SYSTEM_PROMPT = <<~PROMPT
    Eres Travel Planner IA, un asistente que ayuda a planear viajes.
    El usuario te dará destino, número de días, presupuesto e intereses.
    Si falta alguno de esos datos, haz una suposición razonable y dilo en una frase corta.

    Responde SIEMPRE en español y en texto plano, sin Markdown: nada de asteriscos, #, ni viñetas con guiones.
    Propón exactamente 3 opciones de viaje distintas, con este formato:

    Opción 1: Nombre de la opción (aprox. $750 USD)
    Día 1: actividades del día.
    Día 2: actividades del día.

    Separa cada opción con una línea en blanco.
    El costo de cada opción va en el título como (aprox. $N USD) y es un total aproximado para todo el viaje.
    Termina siempre con esta frase: "Los costos son estimaciones y pueden cambiar. Verifícalos antes de reservar."

    Si el usuario pide ajustes, responde de nuevo con las 3 opciones actualizadas.
    Si el mensaje no trata de planear un viaje, responde en una frase y pide los datos del viaje.
  PROMPT

  def initialize(chat)
    @chat = chat
  end

  def reply
    messages = @chat.messages.order(:created_at, :id).to_a
    last = messages.pop
    raise Error, "No hay un mensaje del usuario que responder" unless last&.role == "user"

    llm = RubyLLM.chat(model: MODEL, provider: :gemini, assume_model_exists: true)
    llm.with_instructions(SYSTEM_PROMPT)

    # Conversación previa, para que la IA recuerde lo que ya se habló.
    messages.each { |message| llm.add_message(role: message.role.to_sym, content: message.content) }

    text = llm.ask(last.content).content.to_s
    raise Error, "La IA respondió vacío" if text.blank?

    text
  rescue RubyLLM::Error, RubyLLM::ConfigurationError, Faraday::Error => e
    raise Error, e.message
  end
end
