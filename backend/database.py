import os
import datetime
from sqlalchemy import create_engine, Column, String, Float, Boolean, DateTime
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.orm import sessionmaker

DATABASE_URL = "sqlite:///./pairpath.db"

engine = create_engine(DATABASE_URL, connect_args={"check_same_thread": False})
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()

class User(Base):
    __tablename__ = "users"
    
    uid = Column(String, primary_key=True, index=True)
    name = Column(String, nullable=False)
    phone = Column(String, unique=True, index=True, nullable=False)
    battery = Column(String, default="100")
    profilePic = Column(String, default="")

class SharingSession(Base):
    __tablename__ = "sharing_sessions"
    
    sessionId = Column(String, primary_key=True, index=True)
    senderId = Column(String, nullable=False)
    receiverId = Column(String, nullable=False)
    startTime = Column(DateTime, default=datetime.datetime.utcnow)
    endTime = Column(DateTime, nullable=False)
    active = Column(Boolean, default=True)

class LiveLocation(Base):
    __tablename__ = "live_locations"
    
    uid = Column(String, primary_key=True, index=True)
    latitude = Column(Float, nullable=False)
    longitude = Column(Float, nullable=False)
    timestamp = Column(DateTime, default=datetime.datetime.utcnow)
    speed = Column(Float, default=0.0)
    status = Column(String, default="Idle")  # Idle, Walking, Driving

def init_db():
    Base.metadata.create_all(bind=engine)
    
    # Seed mock data if database is empty
    db = SessionLocal()
    try:
        if db.query(User).count() == 0:
            alice = User(
                uid="alice_uid",
                name="Alice Henderson",
                phone="+1111111111",
                battery="85",
                profilePic="https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=150"
            )
            bob = User(
                uid="bob_uid",
                name="Bob Vance",
                phone="+2222222222",
                battery="92",
                profilePic="https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=150"
            )
            db.add(alice)
            db.add(bob)
            db.commit()
            print("Successfully seeded database with Alice and Bob!")
    except Exception as e:
        print(f"Error seeding database: {e}")
        db.rollback()
    finally:
        db.close()

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
