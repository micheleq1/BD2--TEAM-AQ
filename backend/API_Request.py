from fastapi import FastAPI
from motor.motor_asyncio import AsyncIOMotorClient
from pydantic import BaseModel, Field
from typing import List, Optional

app = FastAPI()

# --- Configurazione Database ---
MONGO_URL = "mongodb://localhost:27017/"
client = AsyncIOMotorClient(MONGO_URL)
db = client["SmartParkingDB"]
collection_Parcheggi = db["parcheggi"]

# --- Modello Dati (Pydantic) ---
class Parcheggio(BaseModel):
    id: str = Field(alias="_id")
    nome: str
    posti_totali: int
    # Mappiamo l'array [lat, lng]
    coordinate: List[float] 
    # Gestiamo le recensioni anche se vuote
    recensioni: List[str] = [] 

    class Config:
        populate_by_name = True

# --- API Endpoints ---
@app.get("/ListaParcheggi", response_model=List[Parcheggio])
async def get_parcheggi():
    parcheggi_list = []
    cursor = collection_Parcheggi.find({})

    async for document in cursor:
        parcheggi_list.append(document)

    return parcheggi_list
