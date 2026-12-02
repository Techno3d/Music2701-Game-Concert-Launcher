const API_URL = "http://127.0.0.1:8888/";

async function sendMessage() {
    try {
        const response = await fetch(API_URL+"submit_vote", {
            method: "POST",
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({
                session_num : 1,
                vote : "hello",
                voter_id : "beans"
            })
        });
        // const response = await fetch(API_URL+"test", {method: "GET"});

        console.log("Request sent:", response.status);

    } catch (error) {
        console.error("API request failed:", error);
    }
}

const events = new EventSource(API_URL + "events");

events.onopen = () => {console.log("Connected to server");};

events.onmessage = (event) => {
    const data = JSON.parse(event.data);
    console.log("Server update:", data);

    // Update your website UI here
};

events.onerror = (error) => {console.log("SSE connection error. Retrying", error);};

document.getElementById("sendButton").addEventListener("click", sendMessage);
