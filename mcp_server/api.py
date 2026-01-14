from typing import Any, Dict

from fastapi import FastAPI, Body
from fastapi.middleware.cors import CORSMiddleware

from mcp_server import recommend_place_core

app = FastAPI(title="Place Recommender HTTP")

# CORS przydaje się jeśli kiedyś odpalisz Flutter Web.
# Dla mobilki nie szkodzi.
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.post("/recommend_place")
async def recommend_place(payload: Dict[str, Any] = Body(...)):
    """
    Flutter -> POST JSON -> {place_id, reason}
    """
    return await recommend_place_core(payload)