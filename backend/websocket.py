from typing import Dict
from fastapi import WebSocket

class ConnectionManager:
    def __init__(self):
        # Maps sessionId -> { uid -> WebSocket }
        self.active_connections: Dict[str, Dict[str, WebSocket]] = {}

    async def connect(self, session_id: str, uid: str, websocket: WebSocket):
        await websocket.accept()
        if session_id not in self.active_connections:
            self.active_connections[session_id] = {}
        
        self.active_connections[session_id][uid] = websocket
        print(f"WebSocket connected: User {uid} in Session {session_id}")

    def disconnect(self, session_id: str, uid: str):
        if session_id in self.active_connections:
            if uid in self.active_connections[session_id]:
                del self.active_connections[session_id][uid]
                print(f"WebSocket disconnected: User {uid} from Session {session_id}")
            if not self.active_connections[session_id]:
                del self.active_connections[session_id]

    async def send_personal_message(self, message: dict, websocket: WebSocket):
        await websocket.send_json(message)

    async def broadcast_to_partner(self, session_id: str, sender_uid: str, message: dict):
        if session_id in self.active_connections:
            for uid, websocket in self.active_connections[session_id].items():
                if uid != sender_uid:
                    try:
                        await websocket.send_json(message)
                    except Exception as e:
                        print(f"Error broadcasting to {uid} in session {session_id}: {e}")

manager = ConnectionManager()
