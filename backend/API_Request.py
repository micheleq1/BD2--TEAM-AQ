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
import re
from pwdlib import PasswordHash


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
collection_Utenti = db["utenti"]
collection_Rilevazioni = db["rilevazioni"]


# --- Gestione password hashata ---
password_hasher = PasswordHash.recommended()


def hash_password(password: str) -> str:
    return password_hasher.hash(password)


def verify_password(password_chiara: str, password_hash_salvata: str) -> bool:
    try:
        return password_hasher.verify(password_chiara, password_hash_salvata)
    except Exception:
        return False


# --- Validatori ---

def valida_email(email: str) -> bool:
    pattern = r"^[^\s@]+@[^\s@]+\.[^\s@]+$"
    return re.match(pattern, email) is not None


def valida_password(password: str) -> bool:
    if len(password) < 8:
        return False
    contiene_lettera = any(c.isalpha() for c in password)
    contiene_numero = any(c.isdigit() for c in password)
    return contiene_lettera and contiene_numero


# --- Funzioni di conversione ---

def serialize_utente(document: dict) -> dict:
    document = dict(document)
    document["_id"] = str(document["_id"])
    document.setdefault("ruolo", "user")
    document.setdefault("preferiti", [])
    document["preferiti"] = [
        str(preferito) for preferito in document.get("preferiti", [])
    ]
    # Non esporre mai la password (né in chiaro né hashata) al client
    document.pop("password", None)
    document.pop("password_hash", None)
    return document


def serialize_parcheggio(document: dict) -> dict:
    document = dict(document)
    document["_id"] = str(document["_id"])
    document.setdefault("recensioni", [])
    return document


# --- Modelli Dati ---

# Collection Parcheggi
class ParcheggioBase(BaseModel):
    nome: str
    posti_totali: int
    coordinate: List[float]
    recensioni: List[str] = Field(default_factory=list)
    città: str


class ParcheggioCreate(ParcheggioBase):
    pass


class ParcheggioUpdate(BaseModel):
    nome: Optional[str] = None
    posti_totali: Optional[int] = None
    coordinate: Optional[List[float]] = None
    recensioni: Optional[List[str]] = None
    città: Optional[str] = None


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
    ruolo: Ruolo = Ruolo.user
    preferiti: List[str] = Field(default_factory=list)


class UtenteCreate(UtenteBase):
    password: str


class UtenteUpdate(BaseModel):
    nome: Optional[str] = None
    cognome: Optional[str] = None
    email: Optional[str] = None
    password: Optional[str] = None
    preferiti: Optional[List[str]] = None


class Utente(UtenteBase):
    id: str = Field(alias="_id")

    model_config = ConfigDict(
        populate_by_name=True,
        arbitrary_types_allowed=True
    )


# Collection Rilevazioni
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
    id_parcheggio: Optional[str] = None
    timestamp: Optional[datetime] = None
    occupazione_percentuale: Optional[float] = None
    posti_liberi: Optional[int] = None
    posti_occupati: Optional[int] = None


class Rilevazione(RilevazioneBase):
    id: str = Field(alias="_id")

    model_config = ConfigDict(
        populate_by_name=True,
        arbitrary_types_allowed=True
    )


class LoginRequest(BaseModel):
    email: str
    password: str


# Funzione che richiama aggiorna_rilevazioni del file API.py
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
async def get_tutti_parcheggi():
    parcheggi_list = []
    async for document in collection_Parcheggi.find({}):
        parcheggi_list.append(serialize_parcheggio(document))
    return parcheggi_list


@app.get("/parcheggio/{id}", response_model=Parcheggio)
async def get_singolo_parcheggio(id: str):
    try:
        obj_id = ObjectId(id)
    except:
        raise HTTPException(status_code=400, detail="ID non valido")

    parcheggio = await collection_Parcheggi.find_one({"_id": obj_id})
    if not parcheggio:
        raise HTTPException(status_code=404, detail="Parcheggio non trovato")

    return serialize_parcheggio(parcheggio)


@app.get("/CercaPerCittà/{citta}", response_model=List[Parcheggio])
async def cerca_per_citta(citta: str):
    parcheggi = []
    async for p in collection_Parcheggi.find({"città": citta}):
        parcheggi.append(serialize_parcheggio(p))

    if not parcheggi:
        raise HTTPException(
            status_code=404,
            detail="Nessun parcheggio disponibile per la città cercata"
        )
    return parcheggi


@app.post("/parcheggio/{id}/recensione")
async def aggiungi_recensione(id: str, recensione: str):
    try:
        obj_id = ObjectId(id)
    except:
        raise HTTPException(status_code=400, detail="ID non valido")

    updated_doc = await collection_Parcheggi.find_one_and_update(
        {"_id": obj_id},
        {"$push": {"recensioni": recensione}},
        return_document=True
    )

    if not updated_doc:
        raise HTTPException(status_code=404, detail="Parcheggio non trovato")

    return serialize_parcheggio(updated_doc)


@app.post("/CreaParcheggio", response_model=Parcheggio, status_code=201)
async def create_parcheggio(parcheggio: ParcheggioCreate):
    nuovo_dict = parcheggio.model_dump()
    result = await collection_Parcheggi.insert_one(nuovo_dict)
    creato = await collection_Parcheggi.find_one({"_id": result.inserted_id})
    return serialize_parcheggio(creato)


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

    return serialize_parcheggio(updated_doc)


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
async def get_tutti_utenti():
    utenti_list = []
    async for document in collection_Utenti.find({}):
        if (
            "nome" not in document or
            "cognome" not in document or
            "email" not in document
        ):
            print("Documento utente incompleto ignorato:", document)
            continue
        utenti_list.append(serialize_utente(document))
    return utenti_list


@app.get("/utente/{id}", response_model=Utente)
async def get_singolo_utente(id: str):
    try:
        obj_id = ObjectId(id)
    except:
        raise HTTPException(status_code=400, detail="ID non valido")

    utente = await collection_Utenti.find_one({"_id": obj_id})
    if not utente:
        raise HTTPException(status_code=404, detail="Utente non trovato")

    return serialize_utente(utente)


@app.post("/CreaUtente", response_model=Utente, status_code=201)
async def create_utente(utente: UtenteCreate):
    email_normalizzata = utente.email.strip().lower()
    password_chiara = utente.password.strip()

    # Validazione formato email
    if not valida_email(email_normalizzata):
        raise HTTPException(
            status_code=400,
            detail="Formato email non valido"
        )

    # Validazione robustezza password
    if not valida_password(password_chiara):
        raise HTTPException(
            status_code=400,
            detail="La password deve contenere almeno 8 caratteri, una lettera e un numero"
        )

    # Controllo unicità email
    esiste = await collection_Utenti.find_one({"email": email_normalizzata})
    if esiste:
        raise HTTPException(
            status_code=400,
            detail="Email già registrata"
        )

    nuovo_dict = utente.model_dump()
    nuovo_dict["email"] = email_normalizzata

    # Sostituisce la password in chiaro con l'hash
    nuovo_dict.pop("password")
    nuovo_dict["password_hash"] = hash_password(password_chiara)

    # Converte eventuali preferiti da stringhe a ObjectId
    preferiti_convertiti = []
    for preferito in nuovo_dict.get("preferiti", []):
        try:
            preferiti_convertiti.append(ObjectId(preferito))
        except:
            raise HTTPException(
                status_code=400,
                detail=f"ID parcheggio preferito non valido: {preferito}"
            )
    nuovo_dict["preferiti"] = preferiti_convertiti

    result = await collection_Utenti.insert_one(nuovo_dict)
    creato = await collection_Utenti.find_one({"_id": result.inserted_id})
    return serialize_utente(creato)


@app.patch("/UpdateUtente/{id}", response_model=Utente)
async def update_utente(id: str, update_data: UtenteUpdate):
    try:
        obj_id = ObjectId(id)
    except:
        raise HTTPException(status_code=400, detail="ID non valido")

    update_dict = update_data.model_dump(exclude_unset=True)
    if not update_dict:
        raise HTTPException(status_code=400, detail="Nessun dato fornito")

    # Validazione e unicità email se viene aggiornata
    if "email" in update_dict:
        nuova_email = update_dict["email"].strip().lower()

        if not valida_email(nuova_email):
            raise HTTPException(
                status_code=400,
                detail="Formato email non valido"
            )

        esiste = await collection_Utenti.find_one({
            "email": nuova_email,
            "_id": {"$ne": obj_id}
        })
        if esiste:
            raise HTTPException(
                status_code=400,
                detail="Email già registrata"
            )

        update_dict["email"] = nuova_email

    # Hash della nuova password se viene aggiornata
    if "password" in update_dict:
        nuova_password = update_dict.pop("password").strip()

        if not valida_password(nuova_password):
            raise HTTPException(
                status_code=400,
                detail="La password deve contenere almeno 8 caratteri, una lettera e un numero"
            )

        update_dict["password_hash"] = hash_password(nuova_password)

    # Conversione preferiti da stringhe a ObjectId
    if "preferiti" in update_dict:
        preferiti_convertiti = []
        for preferito in update_dict["preferiti"]:
            try:
                preferiti_convertiti.append(ObjectId(preferito))
            except:
                raise HTTPException(
                    status_code=400,
                    detail=f"ID parcheggio preferito non valido: {preferito}"
                )
        update_dict["preferiti"] = preferiti_convertiti

    updated_doc = await collection_Utenti.find_one_and_update(
        {"_id": obj_id},
        {
            "$set": update_dict,
            # Rimuove l'eventuale vecchio campo password in chiaro
            "$unset": {"password": ""}
        },
        return_document=True
    )

    if not updated_doc:
        raise HTTPException(status_code=404, detail="Utente non trovato")

    return serialize_utente(updated_doc)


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


# --- API Preferiti Utente ---

@app.get("/Utente/{id}/Preferiti", response_model=List[Parcheggio])
async def get_preferiti_utente(id: str):
    try:
        obj_id_utente = ObjectId(id)
    except:
        raise HTTPException(status_code=400, detail="ID utente non valido")

    utente = await collection_Utenti.find_one({"_id": obj_id_utente})
    if not utente:
        raise HTTPException(status_code=404, detail="Utente non trovato")

    preferiti = utente.get("preferiti", [])
    if not preferiti:
        return []

    object_ids_preferiti = []
    for preferito in preferiti:
        try:
            if isinstance(preferito, ObjectId):
                object_ids_preferiti.append(preferito)
            else:
                object_ids_preferiti.append(ObjectId(preferito))
        except:
            print("ID parcheggio preferito non valido:", preferito)

    if not object_ids_preferiti:
        return []

    parcheggi_preferiti = []
    async for parcheggio in collection_Parcheggi.find({"_id": {"$in": object_ids_preferiti}}):
        parcheggi_preferiti.append(serialize_parcheggio(parcheggio))

    return parcheggi_preferiti


@app.post("/Utente/{id}/Preferiti/{parcheggio_id}")
async def aggiungi_preferito(id: str, parcheggio_id: str):
    try:
        obj_id_utente = ObjectId(id)
    except:
        raise HTTPException(status_code=400, detail="ID utente non valido")

    try:
        obj_id_parcheggio = ObjectId(parcheggio_id)
    except:
        raise HTTPException(status_code=400, detail="ID parcheggio non valido")

    utente = await collection_Utenti.find_one({"_id": obj_id_utente})
    if not utente:
        raise HTTPException(status_code=404, detail="Utente non trovato")

    parcheggio = await collection_Parcheggi.find_one({"_id": obj_id_parcheggio})
    if not parcheggio:
        raise HTTPException(status_code=404, detail="Parcheggio non trovato")

    # Rimuove eventuale vecchio preferito salvato come stringa
    await collection_Utenti.update_one(
        {"_id": obj_id_utente},
        {"$pull": {"preferiti": parcheggio_id}}
    )

    # Salva il preferito come ObjectId
    await collection_Utenti.update_one(
        {"_id": obj_id_utente},
        {"$addToSet": {"preferiti": obj_id_parcheggio}}
    )

    utente_aggiornato = await collection_Utenti.find_one({"_id": obj_id_utente})
    return {
        "status": "success",
        "message": "Parcheggio aggiunto ai preferiti",
        "utente": serialize_utente(utente_aggiornato)
    }


@app.delete("/Utente/{id}/Preferiti/{parcheggio_id}")
async def rimuovi_preferito(id: str, parcheggio_id: str):
    try:
        obj_id_utente = ObjectId(id)
    except:
        raise HTTPException(status_code=400, detail="ID utente non valido")

    try:
        obj_id_parcheggio = ObjectId(parcheggio_id)
    except:
        raise HTTPException(status_code=400, detail="ID parcheggio non valido")

    utente = await collection_Utenti.find_one({"_id": obj_id_utente})
    if not utente:
        raise HTTPException(status_code=404, detail="Utente non trovato")

    # Rimuove sia ObjectId sia eventuale vecchia stringa
    await collection_Utenti.update_one(
        {"_id": obj_id_utente},
        {"$pull": {"preferiti": {"$in": [obj_id_parcheggio, parcheggio_id]}}}
    )

    utente_aggiornato = await collection_Utenti.find_one({"_id": obj_id_utente})
    return {
        "status": "success",
        "message": "Parcheggio rimosso dai preferiti",
        "utente": serialize_utente(utente_aggiornato)
    }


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
    try:
        obj_id = ObjectId(rilevazione.id_parcheggio)
    except:
        raise HTTPException(400, "ID parcheggio non valido")

    parcheggio_db = await collection_Parcheggi.find_one({"_id": obj_id})
    if not parcheggio_db:
        raise HTTPException(404, "Parcheggio non esistente")

    doc = rilevazione.model_dump()
    doc["id_parcheggio"] = obj_id
    doc["parcheggio"] = parcheggio_db["nome"]

    result = await collection_Rilevazioni.insert_one(doc)
    creato = await collection_Rilevazioni.find_one({"_id": result.inserted_id})
    creato["_id"] = str(creato["_id"])
    creato["id_parcheggio"] = str(creato["id_parcheggio"])
    return creato


@app.patch("/UpdateRilevazione/{id}", response_model=Rilevazione)
async def update_rilevazione(id: str, update_data: RilevazioneUpdate):
    try:
        obj_id = ObjectId(id)
    except:
        raise HTTPException(400, "ID non valido")

    update_dict = update_data.model_dump(exclude_unset=True)
    if not update_dict:
        raise HTTPException(400, "Nessun dato fornito")

    if "id_parcheggio" in update_dict:
        try:
            nuovo_id = ObjectId(update_dict["id_parcheggio"])
        except:
            raise HTTPException(400, "ID parcheggio non valido")

        parcheggio_db = await collection_Parcheggi.find_one({"_id": nuovo_id})
        if not parcheggio_db:
            raise HTTPException(404, "Parcheggio non esistente")

        update_dict["id_parcheggio"] = nuovo_id
        update_dict["parcheggio"] = parcheggio_db["nome"]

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
    return {"status": "success", "message": "Rilevazione eliminata", "id": id}


@app.get("/LatestRilevazione/{parcheggio_id}", response_model=Rilevazione)
async def get_ultima_rilevazione(parcheggio_id: str):
    try:
        obj_id = ObjectId(parcheggio_id)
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
    async for p in collection_Parcheggi.find({}):
        r = await collection_Rilevazioni.find_one(
            {"id_parcheggio": ObjectId(p["_id"])},
            sort=[("timestamp", -1)]
        )
        if r:
            risultati.append({
                "parcheggio": p["nome"],
                "coordinate": p["coordinate"],
                "posti_liberi": r["posti_liberi"],
                "posti_occupati": r["posti_occupati"],
                "percentuale_occupazione": r["occupazione_percentuale"],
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
                "posti_occupati": r["posti_occupati"],
                "percentuale_occupazione": r["occupazione_percentuale"]
            })
    return risultati


# --- API Login ---

@app.post("/login")
async def login(data: LoginRequest):
    email_normalizzata = data.email.strip().lower()

    utente = await collection_Utenti.find_one({"email": email_normalizzata})

    if not utente:
        raise HTTPException(status_code=401, detail="Email o password errati")

    password_hash_salvata = utente.get("password_hash")

    if password_hash_salvata:
        # Percorso normale: confronta con l'hash
        password_corretta = verify_password(data.password, password_hash_salvata)
    else:
        # Compatibilità temporanea: utente vecchio con password in chiaro
        password_vecchia = utente.get("password", "")
        password_corretta = password_vecchia == data.password

        if password_corretta:
            # Migra automaticamente la password in chiaro verso l'hash
            await collection_Utenti.update_one(
                {"_id": utente["_id"]},
                {
                    "$set": {"password_hash": hash_password(data.password)},
                    "$unset": {"password": ""}
                }
            )
            utente = await collection_Utenti.find_one({"_id": utente["_id"]})

    if not password_corretta:
        raise HTTPException(status_code=401, detail="Email o password errati")

    utente_pubblico = serialize_utente(utente)

    return {
        "message": "Login riuscito",
        "utente": utente_pubblico,
        "admin": utente_pubblico.get("ruolo") == "admin"
    }