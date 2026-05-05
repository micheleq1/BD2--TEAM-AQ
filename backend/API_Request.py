from fastapi import FastAPI, HTTPException
from motor.motor_asyncio import AsyncIOMotorClient
from pydantic import BaseModel, Field, ConfigDict
from typing import List, Optional
from bson import ObjectId

app = FastAPI()

# --- Configurazione Database ---
MONGO_URL = "mongodb://localhost:27017/"
client = AsyncIOMotorClient(MONGO_URL)
db = client["SmartParkingDB"]
collection_Parcheggi = db["parcheggi"]

# --- Modelli Dati ---

class ParcheggioBase(BaseModel):
    nome: str
    posti_totali: int
    coordinate: List[float]
    recensioni: List[str] = []

class ParcheggioCreate(ParcheggioBase):
    pass

class ParcheggioUpdate(BaseModel):
    nome: Optional[str] = None
    posti_totali: Optional[int] = None
    coordinate: Optional[List[float]] = None
    recensioni: Optional[List[str]] = None

class Parcheggio(ParcheggioBase):

    id: str = Field(alias="_id")

    model_config = ConfigDict(
        populate_by_name=True,
        arbitrary_types_allowed=True
    )

# --- API Endpoints Parcheggio ---

@app.get("/ListaParcheggi", response_model=List[Parcheggio])
async def get_tutti_parcheggi(): # Nome cambiato per evitare duplicati
    parcheggi_list = []
    async for document in collection_Parcheggi.find({}):
        document["_id"] = str(document["_id"])
        parcheggi_list.append(document)
    return parcheggi_list

@app.get("/parcheggio/{id}", response_model=Parcheggio)
async def get_singolo_parcheggio(id: str): # Nome cambiato
    try:
        obj_id = ObjectId(id)
    except:
        raise HTTPException(status_code=400, detail="ID non valido")
        
    parcheggio = await collection_Parcheggi.find_one({"_id": obj_id})
    if not parcheggio:
        raise HTTPException(status_code=404, detail="Parcheggio non trovato")
    
    parcheggio["_id"] = str(parcheggio["_id"])
    return parcheggio

@app.post("/CreaParcheggio", response_model=Parcheggio, status_code=201)
async def create_parcheggio(parcheggio: ParcheggioCreate):
    nuovo_dict = parcheggio.model_dump()
    result = await collection_Parcheggi.insert_one(nuovo_dict)
    
    # Recuperiamo il documento appena creato
    creato = await collection_Parcheggi.find_one({"_id": result.inserted_id})
    creato["_id"] = str(creato["_id"])
    return creato

@app.patch("/UpdateParcheggio/{id}", response_model=Parcheggio)
async def update_parcheggio(id: str, update_data: ParcheggioUpdate):
    try:
        obj_id = ObjectId(id)
    except:
        raise HTTPException(status_code=400, detail="ID non valido")

    update_dict = update_data.model_dump(exclude_unset=True)
    if not update_dict:
        raise HTTPException(status_code=400, detail="Nessun dato fornito")

    updated_doc = await collection_Parcheggi.find_one_and_update(
        {"_id": obj_id},
        {"$set": update_dict},
        return_document=True 
    )

    if not updated_doc:
        raise HTTPException(status_code=404, detail="Parcheggio non trovato")

    updated_doc["_id"] = str(updated_doc["_id"])
    return updated_doc

@app.delete("/DeleteParcheggio/{id}") 
async def delete_parcheggio(id: str):
    try:
        obj_id = ObjectId(id)
    except:
        raise HTTPException(status_code=400, detail="ID non valido")

    result = await collection_Parcheggi.delete_one({"_id": obj_id})
    if result.deleted_count == 0:
        raise HTTPException(status_code=404, detail="Parcheggio non trovato")
    
    return {"status": "success", "message": "Eliminato correttamente"}

# --- API Endpoints Utente ---

