class ChatChannel < ApplicationCable::Channel
  # El cliente se suscribe a un chat específico (id vía params).
  # Solo el propietario del chat puede suscribirse.
  def subscribed
    chat = current_user.chats.find_by(id: params[:id])

    if chat
      stream_for chat
    else
      reject
    end
  end

  def unsubscribed
    # Nada que limpiar: las suscripciones se descartan al desconectar.
  end
end
