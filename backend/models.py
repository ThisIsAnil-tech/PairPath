from pydantic import BaseModel, Field
from typing import Optional
from datetime import datetime

class LoginRequest(BaseModel):
    phone: str

class VerifyOtpRequest(BaseModel):
    phone: str
    code: str

class CreateSessionRequest(BaseModel):
    senderId: str
    receiverPhone: str
    durationMinutes: int = Field(default=60, ge=15, le=1440)  # Min 15m, Max 24h

class RespondSessionRequest(BaseModel):
    accept: bool

class UserResponse(BaseModel):
    uid: str
    name: str
    phone: str
    battery: str
    profilePic: str

    class Config:
        from_attributes = True

class SessionResponse(BaseModel):
    sessionId: str
    senderId: str
    receiverId: str
    startTime: datetime
    endTime: datetime
    active: bool

    class Config:
        from_attributes = True

class LiveLocationUpdate(BaseModel):
    uid: str
    latitude: float
    longitude: float
    speed: float = 0.0
    status: str = "Idle"
    battery: str = "100"
    approximateMode: bool = False
