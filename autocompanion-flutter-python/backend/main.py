"""AutoCompanion FastAPI backend mirroring every Node.js/Express route."""

from __future__ import annotations

import base64
import json
import os
from pathlib import Path
from typing import Any, AsyncGenerator

from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse, StreamingResponse
from google import genai
from google.genai import types
from pydantic import BaseModel, Field

from dijkstra import (
    ROAD_NETWORK_EDGES,
    ROAD_NETWORK_NODES,
    find_shortest_path_dijkstra,
    format_duration,
)

load_dotenv(dotenv_path=Path(__file__).resolve().parent / ".env", override=True)

MODEL_NAME = "gemini-3.5-flash-lite"
ALLOWED_CURRENCIES = {"USD", "EUR", "GBP", "INR", "AUD", "CAD"}
ALLOWED_VEHICLES = {"EV", "Hybrid", "Petrol/Diesel", "Motorcycle", "Transit/Flight"}
ALLOWED_BUDGETS = {"Budget", "Moderate", "Comfort", "Luxury"}
ALLOWED_MIME_TYPES = {"image/jpeg", "image/png", "image/webp", "application/pdf"}

app = FastAPI(title="AutoCompanion API", version="1.0.0")

raw_origins = os.getenv("ALLOWED_ORIGINS", "*").strip()
origins = ["*"] if raw_origins == "*" else [o.strip() for o in raw_origins.split(",") if o.strip()]

app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_credentials=False,
    allow_methods=["GET", "POST", "OPTIONS"],
    allow_headers=["Content-Type", "Authorization"],
)


def _read_api_key() -> str:
    return os.getenv("GEMINI_API_KEY", "").strip().strip('"').strip("'")


def get_gemini_client() -> genai.Client:
    api_key = _read_api_key()
    if not api_key or api_key == "your_gemini_api_key_here":
        raise RuntimeError(
            "GEMINI_API_KEY is not configured in backend/.env. Replace the placeholder with a real key from https://aistudio.google.com/apikey."
        )
    return genai.Client(api_key=api_key)


def classify_error(err: Exception) -> tuple[int, str]:
    msg = str(err) or "Unexpected server error."
    if "GEMINI_API_KEY is not configured" in msg:
        return 500, msg
    if "API_KEY_INVALID" in msg:
        return 400, "API_KEY_INVALID: Please check GEMINI_API_KEY in backend/.env (no spaces or quotes) and restart the Python server."
    if "PERMISSION_DENIED" in msg:
        return 403, f"PERMISSION_DENIED: Your API key lacks access to {MODEL_NAME}. Check key restrictions/API access in Google AI Studio. ({msg})"
    if "RESOURCE_EXHAUSTED" in msg or "429" in msg:
        return 429, "AI rate limit reached. Please wait a moment and try again."
    return 500, msg


def sse_line(payload: dict[str, Any]) -> str:
    return f"data: {json.dumps(payload)}\n\n"


class ExistingDoc(BaseModel):
    title: str = "Document"
    category: str = "Other"
    expiryDate: str = "none"


class TripPlanRequest(BaseModel):
    origin: str = Field(..., min_length=1)
    destination: str = Field(..., min_length=1)
    days: int = Field(3, ge=1, le=14)
    travelers: int = Field(2, ge=1, le=20)
    vehicleMode: str = "EV"
    budgetTier: str = "Moderate"
    currency: str = "USD"
    interests: str = ""
    notes: str = ""
    existingDocuments: list[ExistingDoc] = Field(default_factory=list)
    stream: bool = False


class DocumentExtractRequest(BaseModel):
    base64Data: str | None = None
    mimeType: str | None = None
    rawText: str | None = None


class ChatMessageInput(BaseModel):
    role: str
    content: str


class AssistantChatRequest(BaseModel):
    messages: list[ChatMessageInput] = Field(..., min_length=1)
    contextSummary: str = ""
    stream: bool = False


TRIP_PLAN_SCHEMA: dict[str, Any] = {
    "type": "object",
    "properties": {
        "title": {"type": "string", "description": "Concise trip title."},
        "summary": {"type": "string", "description": "2 concise sentences summarizing the route."},
        "totalDistance": {"type": "string", "description": "Estimated total distance with units, e.g. 640 km."},
        "estimatedDuration": {"type": "string", "description": "Estimated total drive/travel time, e.g. 9h 30m."},
        "estimatedBudget": {"type": "number", "description": "Total estimated trip cost as a number."},
        "budgetBreakdown": {
            "type": "object",
            "properties": {
                "fuelOrTransit": {"type": "number"},
                "stays": {"type": "number"},
                "food": {"type": "number"},
                "activitiesAndTolls": {"type": "number"},
            },
            "required": ["fuelOrTransit", "stays", "food", "activitiesAndTolls"],
        },
        "itineraryDays": {
            "type": "array",
            "items": {
                "type": "object",
                "properties": {
                    "day": {"type": "integer"},
                    "theme": {"type": "string"},
                    "stops": {
                        "type": "array",
                        "items": {
                            "type": "object",
                            "properties": {
                                "time": {"type": "string"},
                                "name": {"type": "string"},
                                "description": {"type": "string"},
                                "category": {
                                    "type": "string",
                                    "description": "Drive, Charging/Fuel, Landmark, Stay, or Food",
                                },
                                "estimatedCost": {"type": "number"},
                            },
                            "required": ["time", "name", "description", "category", "estimatedCost"],
                        },
                    },
                },
                "required": ["day", "theme", "stops"],
            },
        },
        "checklist": {
            "type": "array",
            "items": {
                "type": "object",
                "properties": {
                    "label": {"type": "string"},
                    "category": {"type": "string", "description": "Document, Vehicle, or Packing"},
                },
                "required": ["label", "category"],
            },
        },
        "safetyTips": {
            "type": "array",
            "items": {"type": "string"},
        },
    },
    "required": [
        "title",
        "summary",
        "totalDistance",
        "estimatedDuration",
        "estimatedBudget",
        "budgetBreakdown",
        "itineraryDays",
        "checklist",
        "safetyTips",
    ],
}

DOCUMENT_EXTRACT_SCHEMA: dict[str, Any] = {
    "type": "object",
    "properties": {
        "title": {"type": "string"},
        "category": {"type": "string"},
        "docNumber": {"type": "string"},
        "holderName": {"type": "string"},
        "issuer": {"type": "string"},
        "issueDate": {"type": "string"},
        "expiryDate": {"type": "string"},
        "notes": {"type": "string"},
        "keyDetails": {"type": "array", "items": {"type": "string"}},
    },
    "required": [
        "title",
        "category",
        "docNumber",
        "holderName",
        "issuer",
        "issueDate",
        "expiryDate",
        "notes",
        "keyDetails",
    ],
}


@app.get("/api/health")
def health() -> dict[str, Any]:
    key = _read_api_key()
    return {
        "ok": True,
        "keyConfigured": bool(key and key != "your_gemini_api_key_here"),
        "model": MODEL_NAME,
    }


@app.get("/api/routes/network")
def route_network() -> dict[str, Any]:
    edges = [
        {
            "from": e["from_node"],
            "to": e["to"],
            "distanceKm": e["distanceKm"],
            "minutes": e["minutes"],
            "highway": e["highway"],
        }
        for e in ROAD_NETWORK_EDGES
    ]
    return {"nodes": ROAD_NETWORK_NODES, "edges": edges}


@app.get("/api/routes/shortest")
def shortest_route(
    origin: str = Query(..., min_length=1),
    destination: str = Query(..., min_length=1),
) -> dict[str, Any]:
    result = find_shortest_path_dijkstra(origin, destination)
    if result is None:
        raise HTTPException(status_code=404, detail="No route found between the selected cities.")
    return {**result, "durationText": format_duration(result["durationMinutes"])}


@app.post("/api/trips/plan")
async def plan_trip(body: TripPlanRequest) -> Any:
    selected_currency = body.currency if body.currency in ALLOWED_CURRENCIES else "USD"
    selected_vehicle = body.vehicleMode if body.vehicleMode in ALLOWED_VEHICLES else "EV"
    selected_budget = body.budgetTier if body.budgetTier in ALLOWED_BUDGETS else "Moderate"

    if body.existingDocuments:
        doc_context = "\n".join(
            f"- {d.title} ({d.category}, expires: {d.expiryDate or 'none'})"
            for d in body.existingDocuments[:20]
        )
    else:
        doc_context = "No saved documents yet."

    prompt_parts = [
        f"Plan a practical, realistic {body.days}-day trip from {body.origin[:120]} to {body.destination[:120]}.",
        f"Travelers: {body.travelers}",
        f"Mode / Vehicle: {selected_vehicle}",
        f"Budget Tier: {selected_budget} (currency: {selected_currency})",
    ]
    if body.interests.strip():
        prompt_parts.append(f"Interests & style: {body.interests.strip()[:400]}")
    if body.notes.strip():
        prompt_parts.append(f"Additional notes: {body.notes.strip()[:400]}")
    prompt_parts.append(f"User's current Document Vault:\n{doc_context}")
    prompt_parts.append(
        f"Be geographically accurate and budget-realistic in {selected_currency}. "
        "Include EV charging or fuel stops if applicable, 3-4 focused stops per day with crisp "
        "1-sentence descriptions, 6-10 checklist items, and 4 concise safety/road tips."
    )
    prompt = "\n\n".join(prompt_parts)

    system_instruction = (
        "You are AutoCompanion, an expert road-trip planner and travel compliance advisor. "
        "Think carefully about geography, timing, vehicle range, and realistic pricing, then write "
        "compact JSON following the exact schema requested. Keep every description to one crisp "
        "sentence to finish quickly without losing quality."
    )

    config = types.GenerateContentConfig(
        system_instruction=system_instruction,
        response_mime_type="application/json",
        response_json_schema=TRIP_PLAN_SCHEMA,
        thinking_config=types.ThinkingConfig(thinking_level="high"),
    )

    if body.stream:
        async def event_generator() -> AsyncGenerator[str, None]:
            try:
                client = get_gemini_client()
                yield sse_line(
                    {
                        "type": "stage",
                        "progress": 18,
                        "message": "Analyzing route, distances & vehicle timing...",
                    }
                )
                full_text = ""
                last_stage = "thinking"

                for chunk in client.models.generate_content_stream(
                    model=MODEL_NAME,
                    contents=prompt,
                    config=config,
                ):
                    delta = chunk.text or ""
                    if not delta:
                        continue
                    full_text += delta
                    if last_stage != "safety" and '"safetyTips"' in full_text:
                        last_stage = "safety"
                        yield sse_line(
                            {"type": "stage", "progress": 92, "message": "Adding safety & road notes..."}
                        )
                    elif last_stage not in ("checklist", "safety") and '"checklist"' in full_text:
                        last_stage = "checklist"
                        yield sse_line(
                            {
                                "type": "stage",
                                "progress": 80,
                                "message": "Building document & packing checklist...",
                            }
                        )
                    elif (
                        last_stage not in ("days", "checklist", "safety")
                        and '"itineraryDays"' in full_text
                    ):
                        last_stage = "days"
                        yield sse_line(
                            {
                                "type": "stage",
                                "progress": 58,
                                "message": "Drafting day-by-day stops & costs...",
                            }
                        )
                    elif last_stage == "thinking" and full_text:
                        last_stage = "overview"
                        yield sse_line(
                            {
                                "type": "stage",
                                "progress": 38,
                                "message": "Writing trip overview & budget split...",
                            }
                        )

                raw_text = full_text.strip()
                if not raw_text:
                    yield sse_line(
                        {
                            "type": "error",
                            "error": "The AI service returned an empty itinerary. Please try again.",
                        }
                    )
                    return

                yield sse_line({"type": "done", "plan": json.loads(raw_text)})
            except Exception as err:
                _, message = classify_error(err)
                yield sse_line({"type": "error", "error": message})

        return StreamingResponse(
            event_generator(),
            media_type="text/event-stream",
            headers={"Cache-Control": "no-cache", "X-Accel-Buffering": "no"},
        )

    try:
        client = get_gemini_client()
        response = client.models.generate_content(
            model=MODEL_NAME,
            contents=prompt,
            config=config,
        )
        raw_text = (response.text or "").strip()
        if not raw_text:
            raise RuntimeError("The AI service returned an empty itinerary. Please try again.")
        return JSONResponse(json.loads(raw_text))
    except Exception as err:
        status_code, message = classify_error(err)
        return JSONResponse(status_code=status_code, content={"error": message})


@app.post("/api/documents/extract")
def extract_document(body: DocumentExtractRequest) -> JSONResponse:
    if not body.base64Data and not body.rawText:
        return JSONResponse(
            status_code=400,
            content={"error": "Provide either a document file or pasted text to extract."},
        )

    try:
        client = get_gemini_client()
        parts: list[Any] = []

        if body.base64Data:
            safe_mime = body.mimeType if body.mimeType in ALLOWED_MIME_TYPES else "image/jpeg"
            raw_bytes = base64.b64decode(body.base64Data)
            parts.append(types.Part.from_bytes(data=raw_bytes, mime_type=safe_mime))

        instructions = [
            "Extract key structured metadata from this vehicle or travel document.",
            'Use ISO YYYY-MM-DD format for issueDate and expiryDate if present; otherwise return empty string "".',
            "Category must be one of: Vehicle, Personal ID, Insurance, Travel Booking, Other.",
            "Return concise keyDetails (up to 6 short strings covering policy limits, vehicle plate, booking ref, or restrictions).",
        ]
        if body.rawText:
            instructions.append(f"Additional document text:\n{body.rawText[:8000]}")
        parts.append("\n".join(instructions))

        config = types.GenerateContentConfig(
            system_instruction=(
                "You extract accurate metadata from vehicle registrations, driver licenses, "
                "insurance policies, passports, emission certificates, and travel bookings. "
                "Never invent document numbers or dates not supported by the source."
            ),
            response_mime_type="application/json",
            response_json_schema=DOCUMENT_EXTRACT_SCHEMA,
            thinking_config=types.ThinkingConfig(thinking_level="high"),
        )

        response = client.models.generate_content(
            model=MODEL_NAME,
            contents=parts,
            config=config,
        )
        raw_text = (response.text or "").strip()
        if not raw_text:
            raise RuntimeError("Could not extract metadata from the provided document.")
        return JSONResponse(json.loads(raw_text))
    except Exception as err:
        status_code, message = classify_error(err)
        return JSONResponse(status_code=status_code, content={"error": message})


@app.post("/api/assistant/chat")
async def assistant_chat(body: AssistantChatRequest) -> Any:
    transcript = "\n\n".join(
        f"{'Assistant' if m.role == 'assistant' else 'User'}: {m.content[:2000]}"
        for m in body.messages[-12:]
    )

    system_parts = [
        "You are AutoCompanion, a helpful, concise road-trip planner and document compliance assistant.",
        "Give practical, grounded answers about routes, EV charging/fuel planning, packing checklists, "
        "insurance renewals, and cross-border or domestic vehicle documents.",
        "Keep responses clear, well-structured with short paragraphs or bullet points, and directly "
        "reference the user's trips or documents when provided below.",
    ]
    if body.contextSummary.strip():
        system_parts.append(f"Current user context:\n{body.contextSummary[:3000]}")

    config = types.GenerateContentConfig(
        system_instruction="\n\n".join(system_parts),
        thinking_config=types.ThinkingConfig(thinking_level="high"),
    )

    if body.stream:
        async def event_generator() -> AsyncGenerator[str, None]:
            try:
                client = get_gemini_client()
                full_text = ""
                for chunk in client.models.generate_content_stream(
                    model=MODEL_NAME,
                    contents=transcript,
                    config=config,
                ):
                    delta = chunk.text or ""
                    if not delta:
                        continue
                    full_text += delta
                    yield sse_line({"type": "delta", "text": delta})

                reply = full_text.strip()
                if not reply:
                    yield sse_line({"type": "error", "error": "Assistant returned an empty response."})
                    return
                yield sse_line({"type": "done", "reply": reply})
            except Exception as err:
                _, message = classify_error(err)
                yield sse_line({"type": "error", "error": message})

        return StreamingResponse(
            event_generator(),
            media_type="text/event-stream",
            headers={"Cache-Control": "no-cache", "X-Accel-Buffering": "no"},
        )

    try:
        client = get_gemini_client()
        response = client.models.generate_content(
            model=MODEL_NAME,
            contents=transcript,
            config=config,
        )
        reply = (response.text or "").strip()
        if not reply:
            raise RuntimeError("Assistant returned an empty response.")
        return JSONResponse({"reply": reply})
    except Exception as err:
        status_code, message = classify_error(err)
        return JSONResponse(status_code=status_code, content={"error": message})


if __name__ == "__main__":
    import uvicorn

    uvicorn.run("main:app", host="0.0.0.0", port=int(os.getenv("PORT", "8000")), reload=True)
