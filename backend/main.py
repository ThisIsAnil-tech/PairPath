import uuid
import datetime
from fastapi import FastAPI, Depends, HTTPException, WebSocket, WebSocketDisconnect, status
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy.orm import Session
from typing import List, Optional

from database import init_db, get_db, User, SharingSession, LiveLocation
from models import (
    LoginRequest, VerifyOtpRequest, CreateSessionRequest, 
    RespondSessionRequest, UserResponse, SessionResponse, LiveLocationUpdate
)
from websocket import manager

app = FastAPI(title="PairPath - Mutual Live Location Sharing API")

# Setup CORS for development and cross-platform clients
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.on_event("startup")
def startup_event():
    init_db()

# --- AUTHENTICATION ENDPOINTS (OTP SIMULATION) ---

@app.post("/api/auth/login")
def login(request: LoginRequest, db: Session = Depends(get_db)):
    """
    Simulates sending a phone OTP.
    Creates user if they don't exist yet.
    """
    phone = request.phone.strip()
    if not phone:
        raise HTTPException(status_code=400, detail="Phone number is required")
        
    user = db.query(User).filter(User.phone == phone).first()
    if not user:
        # Create a new user with placeholder name and photo
        uid = f"user_{uuid.uuid4().hex[:8]}"
        user = User(
            uid=uid,
            name=f"User {phone[-4:]}",
            phone=phone,
            battery="100",
            profilePic=f"https://images.unsplash.com/photo-{1500000000000 + int(phone[-4:]) % 10000}?w=150"
        )
        db.add(user)
        db.commit()
        db.refresh(user)
        
    return {"message": "OTP sent successfully", "phone": phone, "code": "123456"}  # Static mock OTP

@app.post("/api/auth/verify", response_model=UserResponse)
def verify_otp(request: VerifyOtpRequest, db: Session = Depends(get_db)):
    """
    Simulates OTP verification. Any login with code '123456' succeeds.
    """
    phone = request.phone.strip()
    code = request.code.strip()
    
    if code != "123456":
        raise HTTPException(status_code=400, detail="Invalid OTP code. Use '123456' for simulation.")
        
    user = db.query(User).filter(User.phone == phone).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
        
    return user

# --- USER ENDPOINTS ---

@app.get("/api/users/me", response_model=UserResponse)
def get_me(uid: str, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.uid == uid).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    return user

@app.put("/api/users/profile", response_model=UserResponse)
def update_profile(uid: str, name: str, battery: str, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.uid == uid).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    user.name = name
    user.battery = battery
    db.commit()
    db.refresh(user)
    return user

@app.get("/api/users/search", response_model=UserResponse)
def search_user(phone: str, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.phone == phone).first()
    if not user:
        raise HTTPException(status_code=404, detail="User with this phone number not found")
    return user

@app.get("/api/users/list", response_model=List[UserResponse])
def list_all_users(exclude_uid: Optional[str] = None, db: Session = Depends(get_db)):
    """Returns list of other registered users to select as tracking partners"""
    query = db.query(User)
    if exclude_uid:
        query = query.filter(User.uid != exclude_uid)
    return query.all()

# --- SHARING SESSION ENDPOINTS ---

@app.post("/api/sessions/request", response_model=SessionResponse)
def request_session(request: CreateSessionRequest, db: Session = Depends(get_db)):
    """
    Sends a request for location sharing.
    Finds the receiver by phone number.
    """
    # 1. Find the receiver
    receiver = db.query(User).filter(User.phone == request.receiverPhone).first()
    if not receiver:
        raise HTTPException(status_code=404, detail="Receiver phone number not found")
        
    if request.senderId == receiver.uid:
        raise HTTPException(status_code=400, detail="You cannot share location with yourself")

    # 2. Deactivate any prior active sessions between these two users
    db.query(SharingSession).filter(
        ((SharingSession.senderId == request.senderId) & (SharingSession.receiverId == receiver.uid)) |
        ((SharingSession.senderId == receiver.uid) & (SharingSession.receiverId == request.senderId))
    ).update({"active": False})
    
    # 3. Create the new session
    session_id = f"session_{uuid.uuid4().hex[:12]}"
    start_time = datetime.datetime.utcnow()
    end_time = start_time + datetime.timedelta(minutes=request.durationMinutes)
    
    session = SharingSession(
        sessionId=session_id,
        senderId=request.senderId,
        receiverId=receiver.uid,
        startTime=start_time,
        endTime=end_time,
        active=True  # Becomes active but requires mutual accept. In our flow, receiver must respond.
    )
    db.add(session)
    db.commit()
    db.refresh(session)
    
    return session

@app.get("/api/sessions/active", response_model=List[SessionResponse])
def get_active_sessions(uid: str, db: Session = Depends(get_db)):
    """Gets all currently active or pending sessions involving this user"""
    # Auto-expire sessions whose endTime has passed
    now = datetime.datetime.utcnow()
    db.query(SharingSession).filter(
        SharingSession.active == True,
        SharingSession.endTime < now
    ).update({"active": False})
    db.commit()

    return db.query(SharingSession).filter(
        (SharingSession.active == True) & 
        ((SharingSession.senderId == uid) | (SharingSession.receiverId == uid))
    ).all()

@app.post("/api/sessions/{session_id}/respond", response_model=SessionResponse)
def respond_session(session_id: str, request: RespondSessionRequest, db: Session = Depends(get_db)):
    """Accept or reject an incoming location sharing request"""
    session = db.query(SharingSession).filter(SharingSession.sessionId == session_id).first()
    if not session:
        raise HTTPException(status_code=404, detail="Session not found")
        
    if not session.active:
        raise HTTPException(status_code=400, detail="Session has expired or already ended")
        
    if request.accept:
        # Extend endTime to reflect true sharing window starting now
        duration = session.endTime - session.startTime
        session.startTime = datetime.datetime.utcnow()
        session.endTime = session.startTime + duration
    else:
        session.active = False
        
    db.commit()
    db.refresh(session)
    return session

@app.post("/api/sessions/{session_id}/revoke")
def revoke_session(session_id: str, db: Session = Depends(get_db)):
    """Immediately stop sharing location and deactivate session"""
    session = db.query(SharingSession).filter(SharingSession.sessionId == session_id).first()
    if not session:
        raise HTTPException(status_code=404, detail="Session not found")
        
    session.active = False
    db.commit()
    return {"message": "Location sharing revoked successfully", "sessionId": session_id}

@app.get("/api/sessions/{session_id}/partner", response_model=UserResponse)
def get_session_partner(session_id: str, uid: str, db: Session = Depends(get_db)):
    """Helper to fetch the details of the other user in this session"""
    session = db.query(SharingSession).filter(SharingSession.sessionId == session_id).first()
    if not session:
        raise HTTPException(status_code=404, detail="Session not found")
        
    partner_id = session.receiverId if session.senderId == uid else session.senderId
    partner = db.query(User).filter(User.uid == partner_id).first()
    if not partner:
        raise HTTPException(status_code=404, detail="Partner not found")
    return partner

@app.get("/api/sessions/{session_id}/location/{uid}", response_model=LiveLocationUpdate)
def get_last_known_location(session_id: str, uid: str, db: Session = Depends(get_db)):
    """Helper to fetch partner's latest cached location from database"""
    session = db.query(SharingSession).filter(SharingSession.sessionId == session_id).first()
    if not session:
        raise HTTPException(status_code=404, detail="Session not found")
        
    loc = db.query(LiveLocation).filter(LiveLocation.uid == uid).first()
    if not loc:
        # Return fallback placeholder coordinates if they haven't streamed yet
        return LiveLocationUpdate(
            uid=uid,
            latitude=37.7749,
            longitude=-122.4194,
            speed=0.0,
            status="Idle",
            battery="100",
            approximateMode=False
        )
    
    # Sync battery level from User table
    user = db.query(User).filter(User.uid == uid).first()
    battery_str = user.battery if user else "100"

    return LiveLocationUpdate(
        uid=loc.uid,
        latitude=loc.latitude,
        longitude=loc.longitude,
        speed=loc.speed,
        status=loc.status,
        battery=battery_str,
        approximateMode=False
    )

# --- REAL-TIME WEBSOCKET ROUTE ---

@app.websocket("/ws/session/{session_id}/{uid}")
async def websocket_endpoint(websocket: WebSocket, session_id: str, uid: str):
    """
    Bi-directional socket endpoint for exchanging coordinates,
    battery percentage, statuses, and emergency safety signals.
    """
    # 1. Connect and register client
    await manager.connect(session_id, uid, websocket)
    
    # Let SQLAlchemy session be fetched within loop safely
    try:
        while True:
            # Receive data payload from client
            data = await websocket.receive_json()
            msg_type = data.get("type")
            
            if msg_type == "location_update":
                # Extract and parse telemetry
                lat = float(data.get("latitude", 0.0))
                lng = float(data.get("longitude", 0.0))
                speed = float(data.get("speed", 0.0))
                status_str = str(data.get("status", "Idle"))
                battery = str(data.get("battery", "100"))
                approx_mode = bool(data.get("approximateMode", False))
                
                # Write to database (cache last known coordinate & sync battery)
                db = next(get_db())
                try:
                    loc = db.query(LiveLocation).filter(LiveLocation.uid == uid).first()
                    if not loc:
                        loc = LiveLocation(uid=uid, latitude=lat, longitude=lng, speed=speed, status=status_str)
                        db.add(loc)
                    else:
                        loc.latitude = lat
                        loc.longitude = lng
                        loc.speed = speed
                        loc.status = status_str
                        loc.timestamp = datetime.datetime.utcnow()
                        
                    # Sync battery in user table too
                    user = db.query(User).filter(User.uid == uid).first()
                    if user:
                        user.battery = battery
                        
                    db.commit()
                except Exception as e:
                    print(f"Error caching location in WebSocket: {e}")
                    db.rollback()
                finally:
                    db.close()
                
                # Forward coordinates to the active partner in session
                await manager.broadcast_to_partner(session_id, uid, {
                    "type": "location_update",
                    "uid": uid,
                    "latitude": lat,
                    "longitude": lng,
                    "speed": speed,
                    "status": status_str,
                    "battery": battery,
                    "approximateMode": approx_mode
                })
                
            elif msg_type == "sos_alert":
                is_active = bool(data.get("active", False))
                print(f"SOS ALERT TRIGGERED BY {uid}: active={is_active}")
                await manager.broadcast_to_partner(session_id, uid, {
                    "type": "sos_alert",
                    "uid": uid,
                    "active": is_active
                })
                
            elif msg_type == "reached_safely":
                print(f"User {uid} confirmed Reached Safely. Revoking session.")
                # Mark session inactive in DB
                db = next(get_db())
                try:
                    sess = db.query(SharingSession).filter(SharingSession.sessionId == session_id).first()
                    if sess:
                        sess.active = False
                        db.commit()
                finally:
                    db.close()
                # Alert partner
                await manager.broadcast_to_partner(session_id, uid, {
                    "type": "reached_safely",
                    "uid": uid
                })
                
            elif msg_type == "revoke":
                print(f"Location sharing revoked by {uid} inside WebSocket.")
                # Mark session inactive in DB
                db = next(get_db())
                try:
                    sess = db.query(SharingSession).filter(SharingSession.sessionId == session_id).first()
                    if sess:
                        sess.active = False
                        db.commit()
                finally:
                    db.close()
                # Alert partner to drop connection
                await manager.broadcast_to_partner(session_id, uid, {
                    "type": "revoke",
                    "uid": uid
                })
                
    except WebSocketDisconnect:
        manager.disconnect(session_id, uid)
    except Exception as e:
        print(f"WebSocket error for user {uid}: {e}")
        manager.disconnect(session_id, uid)
