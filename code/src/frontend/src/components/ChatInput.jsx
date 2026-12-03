import { useState } from "react";
import { Send } from "lucide-react";

function ChatInput({ onSend, channelName = "general" }) {
  const [message, setMessage] = useState("");

  const handleSubmit = (event) => {
    event.preventDefault();

    if (!message.trim()) {
      return;
    }

    onSend(message);

    setMessage("");
  };

  const handleKeyDown = (event) => {
    if (event.key === "Enter" && !event.shiftKey) {
      event.preventDefault();
      handleSubmit(event);
    }
  };

  return (
    <form
      className="message-input-wrapper"
      onSubmit={handleSubmit}
    >
      <textarea
        value={message}
        onChange={(event) =>
          setMessage(event.target.value)
        }
        onKeyDown={handleKeyDown}
        placeholder={`Message #${channelName}...`}
        rows="1"
      />

      <button
        type="submit"
        className="send-button"
        disabled={!message.trim()}
        title="Send message"
      >
        <Send size={15} />
      </button>
    </form>
  );
}

export default ChatInput;