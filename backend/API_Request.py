from fastapi import FastAPI, HTTPException
from motor.motor_asyncio import AsyncIOMotorClient
from pydantic import BaseModel, Field, ConfigDict
from typing import List, Optional
from bson import ObjectId
from enum import Enum
from datetime import datetime
from API import aggiorna_rilevazioni
import asyncio
from contextlib import asynccontextmanager

@asynccontextmanager
async def lifespan(app: FastAPI):
    task = asyncio.create_task(scheduler(db))
    yield
    task.cancel()

app = FastAPI(lifespan=lifespan)

# --- Configurazione Database ---
MONGO_URL = "mongodb://localhost:27017/"
client = AsyncIOMotorClient(MONGO_URL)
db = client["SmartParkingDB"]
collection_Parcheggi = db["parcheggi"]
collection_Utenti=db["utenti"]
collection_Rilevazioni=db["rilevazioni"]
# --- Modelli Dati ---
#Collection Parcheggi
class ParcheggioBase(BaseModel):
    nome: str
    posti_totali: int
    coordinate: List[float]
    recensioni: List[str] = []
    città: str

class ParcheggioCreate(ParcheggioBase):
    pass

class ParcheggioUpdate(BaseModel):
    nome: Optional[str] = None
    posti_totali: Optional[int] = None
    coordinate: Optional[List[float]] = None
    recensioni: Optional[List[str]] = None
    città: Optional[str]=None

class Parcheggio(ParcheggioBase):

    id: str = Field(alias="_id")

    model_config = ConfigDict(
        populate_by_name=True,
        arbitrary_types_allowed=True
    )

# Collection Utenti
class Ruolo(str, Enum):
    user = "user"
    admin = "admin"
class UtenteBase(BaseModel):
    nome: str
    cognome: str
    email: str
    password: str
    ruolo: Ruolo=Ruolo.user
    preferiti: List[str]=[]
class UtenteCreate(UtenteBase):
    pass    
class UtenteUpdate(BaseModel):
    nome: Optional[str]=None
    cognome: Optional[str]=None
    email: Optional[str]=None
    password: Optional[str]=None
    preferiti: Optional[List[str]]=None
class Utente(UtenteBase):

    id: str = Field(alias="_id")

    model_config = ConfigDict(
        populate_by_name=True,
        arbitrary_types_allowed=True
    )

 #Collection Rilevazioni
class RilevazioneBase(BaseModel):
    id_parcheggio: str
    timestamp: datetime
    occupazione_percentuale: float
    parcheggio: str
    posti_liberi: int
    posti_occupati: int
class RilevazioneCreate(BaseModel):
    id_parcheggio: str
    timestamp: datetime
    occupazione_percentuale: float
    posti_liberi: int
    posti_occupati: int
class RilevazioneUpdate(BaseModel):
    id_parcheggio: Optional[str]=None
    timestamp: Optional[datetime]=None
    occupazione_percentuale: Optional[float]=None
    posti_liberi: Optional[int]=None
    posti_occupati: Optional[int]=None 
class Rilevazione(RilevazioneBase):

    id: str = Field(alias="_id")

    model_config = ConfigDict(
        populate_by_name=True,
        arbitrary_types_allowed=True
    )

class LoginRequest(BaseModel):
    email:str
    password:str

#funzione che rischiama aggiorna_rilevazioni del file API.py
async def scheduler(db):
    while True:
        try:
            await aggiorna_rilevazioni(db)
            print("✔ aggiornamento completato")
        except Exception as e:
            print("❌ errore scheduler:", e)

        await asyncio.sleep(600)              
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

@app.get("/CercaPerCittà/{citta}", response_model=List[Parcheggio])
async def cerca_per_citta(citta: str):

    parcheggi = []

    async for p in collection_Parcheggi.find({"città": citta}):
        p["_id"] = str(p["_id"])
        parcheggi.append(p)

    if not parcheggi:
        raise HTTPException(
            status_code=404,
            detail="Nessun parcheggio disponibile per la città cercata"
        )

    return parcheggi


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
@app.get("/ListaUtenti", response_model=List[Utente])
async def get_tutti_utenti(): # Nome cambiato per evitare duplicati
    utenti_list = []
    async for document in collection_Utenti.find({}):
        document["_id"] = str(document["_id"])
        utenti_list.append(document)
    return utenti_list

@app.get("/utente/{id}", response_model=Utente)
async def get_singolo_utente(id: str): # Nome cambiato
    try:
        obj_id = ObjectId(id)
    except:
        raise HTTPException(status_code=400, detail="ID non valido")
        
    utente = await collection_Utenti.find_one({"_id": obj_id})
    if not utente:
        raise HTTPException(status_code=404, detail="Utente non trovato")
    
    utente["_id"] = str(utente["_id"])
    return utente

@app.post("/CreaUtente", response_model=Utente, status_code=201)
async def create_utente(utente: UtenteCreate):

    # controlla email duplicata
    esiste = await collection_Utenti.find_one({"email": utente.email})
    if esiste:
        raise HTTPException(status_code=400, detail="Email già registrata")

    nuovo_dict = utente.model_dump()

    result = await collection_Utenti.insert_one(nuovo_dict)

    creato = await collection_Utenti.find_one({"_id": result.inserted_id})
    creato["_id"] = str(creato["_id"])

    return creato

@app.patch("/UpdateUtente/{id}", response_model=Utente)
async def update_utente(id: str, update_data: UtenteUpdate):
    try:
        obj_id = ObjectId(id)
    except:
        raise HTTPException(status_code=400, detail="ID non valido")

    update_dict = update_data.model_dump(exclude_unset=True)
    if not update_dict:
        raise HTTPException(status_code=400, detail="Nessun dato fornito")

    updated_doc = await collection_Utenti.find_one_and_update(
        {"_id": obj_id},
        {"$set": update_dict},
        return_document=True 
    )

    if not updated_doc:
        raise HTTPException(status_code=404, detail="Utente non trovato")

    updated_doc["_id"] = str(updated_doc["_id"])
    return updated_doc

@app.delete("/DeleteUtente/{id}") 
async def delete_utente(id: str):
    try:
        obj_id = ObjectId(id)
    except:
        raise HTTPException(status_code=400, detail="ID non valido")

    result = await collection_Utenti.delete_one({"_id": obj_id})
    if result.deleted_count == 0:
        raise HTTPException(status_code=404, detail="Utente non trovato")
    
    return {"status": "success", "message": "Eliminato correttamente"}
# --- API Endpoints Rilevazione ---
@app.get("/ListaRilevazioni", response_model=List[Rilevazione])
async def get_tutte_rilevazioni():
    rilevazioni_list = []

    async for document in collection_Rilevazioni.find({}).sort("timestamp", -1):
        document["_id"] = str(document["_id"])
        document["id_parcheggio"] = str(document["id_parcheggio"])
        rilevazioni_list.append(document)

    return rilevazioni_list

@app.post("/CreaRilevazione", response_model=Rilevazione, status_code=201)
async def create_rilevazione(rilevazione: RilevazioneCreate):

    # 1️⃣ controllo id valido
    try:
        obj_id = ObjectId(rilevazione.id_parcheggio)
    except:
        raise HTTPException(400, "ID parcheggio non valido")

    # 2️⃣ verifica esistenza parcheggio
    parcheggio_db = await collection_Parcheggi.find_one({"_id": obj_id})

    if not parcheggio_db:
        raise HTTPException(404, "Parcheggio non esistente")

    

    # 4️⃣ costruzione documento corretto
    doc = rilevazione.model_dump()
    doc["id_parcheggio"] = obj_id  # 🔥 salva come ObjectId
    doc["parcheggio"] = parcheggio_db["nome"]

    # 5️⃣ insert
    result = await collection_Rilevazioni.insert_one(doc)

    creato = await collection_Rilevazioni.find_one({"_id": result.inserted_id})

    creato["_id"] = str(creato["_id"])
    creato["id_parcheggio"] = str(creato["id_parcheggio"])

    return creato

@app.patch("/UpdateRilevazione/{id}", response_model=Rilevazione)
async def update_rilevazione(id: str, update_data: RilevazioneUpdate):

    # 1️⃣ controllo id rilevazione
    try:
        obj_id = ObjectId(id)
    except:
        raise HTTPException(400, "ID non valido")

    update_dict = update_data.model_dump(exclude_unset=True)

    if not update_dict:
        raise HTTPException(400, "Nessun dato fornito")

    # 🔥 2️⃣ SE CAMBIA ID PARCHEGGIO → VALIDAZIONE
    if "id_parcheggio" in update_dict:

        try:
            nuovo_id = ObjectId(update_dict["id_parcheggio"])
        except:
            raise HTTPException(400, "ID parcheggio non valido")

        parcheggio_db = await collection_Parcheggi.find_one({"_id": nuovo_id})

        if not parcheggio_db:
            raise HTTPException(404, "Parcheggio non esistente")

        # 🔥 aggiorna id + nome coerente
        update_dict["id_parcheggio"] = nuovo_id
        update_dict["parcheggio"] = parcheggio_db["nome"]

    # 🔥 3️⃣ UPDATE
    updated_doc = await collection_Rilevazioni.find_one_and_update(
        {"_id": obj_id},
        {"$set": update_dict},
        return_document=True
    )

    if not updated_doc:
        raise HTTPException(404, "Rilevazione non trovata")

    updated_doc["_id"] = str(updated_doc["_id"])
    updated_doc["id_parcheggio"] = str(updated_doc["id_parcheggio"])

    return updated_doc

@app.delete("/DeleteRilevazione/{id}")
async def delete_rilevazione(id: str):

    try:
        obj_id = ObjectId(id)
    except:
        raise HTTPException(400, "ID non valido")

    rilevazione = await collection_Rilevazioni.find_one({"_id": obj_id})

    if not rilevazione:
        raise HTTPException(404, "Rilevazione non trovata")

    await collection_Rilevazioni.delete_one({"_id": obj_id})

    return {
        "status": "success",
        "message": "Rilevazione eliminata",
        "id": id
    }


@app.get("/LatestRilevazione/{parcheggio_id}", response_model=Rilevazione)
async def get_ultima_rilevazione(parcheggio_id: str):

    try:
        obj_id = ObjectId(parcheggio_id)
        print("oggetto: ", obj_id)
    except:
        raise HTTPException(400, "ID non valido")

    r = await collection_Rilevazioni.find_one(
        {"id_parcheggio": obj_id},
        sort=[("timestamp", -1)]
    )

    if not r:
        raise HTTPException(404, "Nessuna rilevazione trovata")

    r["_id"] = str(r["_id"])
    r["id_parcheggio"] = str(r["id_parcheggio"]) 
    return r
@app.get("/Rilevazioni/StatoAttuale")
async def stato_attuale():
    risultati = []

    parcheggi = collection_Parcheggi.find({})

    async for p in parcheggi:
        r = await collection_Rilevazioni.find_one(
            {"id_parcheggio": ObjectId(p["_id"])},
            sort=[("timestamp", -1)]
        )

        if r:
            risultati.append({
                "parcheggio": p["nome"],
                "posti_liberi": r["posti_liberi"],
                "posti_occupati":r["posti_occupati"],
                "percentuale_occupazione":r["occupazione_percentuale"],
                "timestamp": r["timestamp"]
            })

    return risultati

@app.get("/Disponibilità")
async def parcheggi_disponibili():
    risultati = []

    async for p in collection_Parcheggi.find({}):
        r = await collection_Rilevazioni.find_one(
            {"id_parcheggio": ObjectId(p["_id"])},
            sort=[("timestamp", -1)]
        )

        if r and r["posti_liberi"] > 0:
            risultati.append({
                "parcheggio": p["nome"],
                "coordinate": p["coordinate"],
                "posti_liberi": r["posti_liberi"],
                "posti_occupati":r["posti_occupati"],
                "percentuale_occupazione":r["occupazione_percentuale"]
            })

    return risultati

# --- API: Endpoints Login
@app.post("/login")
async def login(data: LoginRequest):

    # 🔥 ADMIN HARDCODED
    if data.email == "admin" and data.password == "admin":
        return {
            "message": "Login admin riuscito",
            "admin": True
        }

    utente = await collection_Utenti.find_one({
        "email": data.email,
        "password": data.password
    })

    if not utente:
        raise HTTPException(
            status_code=401,
            detail="Email o password errati"
        )

    utente["_id"] = str(utente["_id"])

    return {
        "message": "Login riuscito",
        "utente": utente,
        "admin": False
    }