import pytest
from fastapi import WebSocketDisconnect
from fastapi.testclient import TestClient

from server import app


def test_home_serves_chat_page():
    with TestClient(app) as client:
        response = client.get("/")

    assert response.status_code == 200
    assert response.headers["content-type"].startswith("text/html")
    assert "<title>Chat</title>" in response.text


def test_two_clients_exchange_messages():
    with (
        TestClient(app) as client,
        client.websocket_connect("/ws") as first,
        client.websocket_connect("/ws") as second,
    ):
        first.send_text("Hello")
        assert second.receive_text() == "Hello"

        second.send_text("Hi")
        assert first.receive_text() == "Hi"


def test_third_client_is_rejected():
    with (
        TestClient(app) as client,
        client.websocket_connect("/ws"),
        client.websocket_connect("/ws"),
    ):
        with pytest.raises(WebSocketDisconnect) as closed, client.websocket_connect("/ws") as third:
            third.receive_text()

        assert closed.value.code == 1008
        assert closed.value.reason == "Chat is full"
