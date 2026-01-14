from __future__ import annotations

import os
import json
from typing import Any, Dict, Optional, List, Literal, Tuple

import httpx
from pydantic import BaseModel, Field, ConfigDict
from fastmcp import FastMCP

mcp = FastMCP("Place Recommender")

###############
# Modele danych
###############

CategoryName = Literal["Ulubione", "Do odwiedzenia", "Jedzenie", "Inne"]
SortKey = Literal["distance", "rating", "price", "open_now"]
Preference = Literal["distance", "rating", "price"]

class Place(BaseModel):
    model_config = ConfigDict(extra="allow")

    place_id: str
    name: str

    distance_m: Optional[float] = Field(default=None, description="Odległość w metrach")
    price_level: Optional[int] = Field(default=None, description="0-4 (jak w Google Places)")
    rating: Optional[float] = None
    open_now: Optional[bool] = None

    categories: Optional[List[str]] = None
    address: Optional[str] = None

class SavedPlace(Place):
    category: CategoryName = Field(..., description="Kategoria zapisu")

class RecommendInput(BaseModel):
    searched_places: List[Place] = Field(..., description="Lista wyszukanych miejsc")
    saved_places: List[SavedPlace] = Field(default_factory=list, description="Lista zapisanych miejsc użytkownika wraz z kategoriami")

    sort_by: Tuple[SortKey, SortKey] = Field(
        default=("distance", "rating"),
        description='Dwa priorytety sortowania, np. ["distance","rating"]'
    )

    preference: Preference = Field(
        default="distance",
        description="Najważniejsze kryterium dla użytkownika: distance / price / rating"
    )

    user_query: Optional[str] = Field(
        default=None,
        description="Preferencje tekstowe użytkownika, np. 'pizza, otwarte teraz, tanio'"
    )
    user_location: Optional[Dict[str, float]] = Field(
        default=None, description="Opcjonalnie: {'lat': ..., 'lng': ...}"
    )

class RecommendOutput(BaseModel):
    place_id: str
    reason: str


##################
# Groq "agent"
##################

GROQ_API_KEY = os.getenv("GROQ_API_KEY")
GROQ_URL = "https://api.groq.com/openai/v1/chat/completions"
GROQ_MODEL = os.getenv("GROQ_MODEL", "llama-3.1-8b-instant")

def _system_prompt() -> str:
    return (
        "Jesteś agentem rekomendującym miejsce. "
        "Masz wybrać JEDNO miejsce z listy searched_places i zwrócić wyłącznie poprawny JSON "
        'w formacie: {"place_id":"...","reason":"..."}.\n'
        "Nie dodawaj żadnego tekstu poza JSON. "
        "Uzasadnienie ma być krótkie (1-2 zdania) i odnosić się do preferencji użytkownika."
    )

def _user_prompt(input_data: RecommendInput) -> str:
    searched = [
        {
            "place_id": p.place_id,
            "name": p.name,
            "distance_m": p.distance_m,
            "price_level": p.price_level,
            "rating": p.rating,
            "open_now": p.open_now,
            "categories": p.categories,
        }
        for p in input_data.searched_places
    ]
    saved = [
        {
            "place_id": p.place_id,
            "name": p.name,
            "category": p.category,
            "categories": p.categories,
            "rating": p.rating,
            "price_level": p.price_level,
        }
        for p in input_data.saved_places
    ]

    return json.dumps(
        {
            "task": "choose_best_place",
            "sort_by": list(input_data.sort_by),
            "preference": input_data.preference,
            "user_query": input_data.user_query,
            "user_location": input_data.user_location,
            "searched_places": searched,
            "saved_places": saved,
            "rules": [
                "Zwróć place_id z searched_places.",
                "Jeśli brak danych do porównania, wybierz najbardziej sensowne (np. najwyższy rating).",
                "Uzasadnienie krótko: dlaczego to pasuje do preference/sort_by/user_query."
            ],
        },
        ensure_ascii=False,
    )

async def ask_groq(input_data: RecommendInput) -> Optional[RecommendOutput]:
    if not GROQ_API_KEY:
        print("[GROQ] Brak GROQ_API_KEY")
        return None

    payload = {
        "model": GROQ_MODEL,
        "messages": [
            {"role": "system", "content": _system_prompt()},
            {"role": "user", "content": _user_prompt(input_data)},
        ],
        "temperature": 0.2,
        "max_tokens": 200,
    }

    try:
        async with httpx.AsyncClient(timeout=30) as client:
            resp = await client.post(
                GROQ_URL,
                headers={
                    "Authorization": f"Bearer {GROQ_API_KEY}",
                    "Content-Type": "application/json",
                },
                json=payload,
            )
            resp.raise_for_status()
            content = resp.json()["choices"][0]["message"]["content"]

        content = content.strip()
        if content.startswith("```"):
            content = content.strip("`")
            content = content.split("\n", 1)[-1].strip()

        data = json.loads(content)
        if isinstance(data, dict) and "place_id" in data and "reason" in data:
            return RecommendOutput(place_id=str(data["place_id"]), reason=str(data["reason"]))
    except Exception:
        print("[GROQ] Błąd podczas zapytania do GROQ lub parsowania odpowiedzi")
        return None

    return None


# =======================
# FALLBACK: RANKING HEURYSTYCZNY (zostaje)
# =======================

def _safe_num(x: Optional[float], default: float) -> float:
    return default if x is None else float(x)

def _place_sort_key(place: Place, k: SortKey) -> float:
    if k == "distance":
        return _safe_num(place.distance_m, 10**12)
    if k == "price":
        return _safe_num(place.price_level, 10**6)
    if k == "rating":
        return -_safe_num(place.rating, -1.0)
    if k == "open_now":
        return 0.0 if place.open_now is True else 1.0
    return 10**9

def fallback_choice(input_data: RecommendInput) -> RecommendOutput:
    candidates = input_data.searched_places[:]
    if not candidates:
        return RecommendOutput(place_id="", reason="Brak wyszukanych miejsc.")

    sort1, sort2 = input_data.sort_by

    def final_score(p: Place) -> float:
        base1 = _place_sort_key(p, sort1)
        base2 = _place_sort_key(p, sort2)

        pref_penalty = 0.0
        if input_data.preference == "distance":
            pref_penalty = _place_sort_key(p, "distance") * 0.15
        elif input_data.preference == "price":
            pref_penalty = _place_sort_key(p, "price") * 0.25
        elif input_data.preference == "rating":
            pref_penalty = _place_sort_key(p, "rating") * 0.5

        open_bonus = -0.3 if p.open_now is True else 0.0
        return (base1 * 1.0) + (base2 * 0.6) + pref_penalty + open_bonus

    candidates.sort(key=final_score)
    best = candidates[0]

    parts: List[str] = []
    parts.append(f"Priorytet sortowania: {sort1} → {sort2}.")
    parts.append(f"Najważniejsze: {input_data.preference}.")
    if best.open_now is True:
        parts.append("Otwarte teraz.")
    if best.distance_m is not None:
        parts.append(f"~{int(best.distance_m)} m.")
    if best.price_level is not None:
        parts.append(f"Cena: {best.price_level}.")
    if best.rating is not None:
        parts.append(f"Ocena: {best.rating}.")

    return RecommendOutput(place_id=best.place_id, reason=" ".join(parts))


# =======================
# MCP TOOL
# =======================

async def recommend_place_core(payload: Dict[str, Any]) -> Dict[str, Any]:
    input_data = RecommendInput(**payload)

    groq_answer = await ask_groq(input_data)
    if groq_answer and groq_answer.place_id:
        return groq_answer.model_dump()
    return fallback_choice(input_data).model_dump()

@mcp.tool(
    name="recommend_place",
    description="Wybiera najlepsze miejsce z wyszukanych miejsc, używając zapisanych miejsc jako kontekstu oraz klucza sortowania/preferencji."
)
async def recommend_place(payload: Dict[str, Any]) -> Dict[str, Any]:
    return await recommend_place_core(payload)

if __name__ == "__main__":
    mcp.run(transport="stdio")