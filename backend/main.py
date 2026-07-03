# ─────────────────────────────────────────────────────────────────────────────
# Coconut Disease Detection — FastAPI Backend
# ─────────────────────────────────────────────────────────────────────────────
# Setup:
#   1. pip install -r requirements.txt
#   2. Copy .env.example → .env  and fill in your Gemini API key
#   3. Run: uvicorn main:app --host 0.0.0.0 --port 8000 --reload
#
# Endpoints:
#   GET  /health           - server health check
#   POST /predict          - image → disease classification
#   POST /chat             - text → Gemini chatbot response
# ─────────────────────────────────────────────────────────────────────────────

import os
import io
import json
import logging
from pathlib import Path

import numpy as np
from PIL import Image

import google.generativeai as genai
from fastapi import FastAPI, File, UploadFile, HTTPException, Form
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from pydantic import BaseModel
from dotenv import load_dotenv

# ── Load environment variables ────────────────────────────────────────────────
env_path = Path(__file__).parent / ".env"
load_dotenv(dotenv_path=env_path)
GEMINI_API_KEY = os.getenv("GEMINI_API_KEY", "")

# ── Logging ───────────────────────────────────────────────────────────────────
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# ── FastAPI app ───────────────────────────────────────────────────────────────
app = FastAPI(
    title="Coconut Disease Detection API",
    description="Backend API for the CocoDetect Flutter app",
    version="1.0.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],          
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ── Constants ─────────────────────────────────────────────────────────────────
CLASS_LABELS = [
    "Black Veevil",
    "Caterpillar",
    "Good Leaves",
    "Others",
    "Red Veevil",
    "White Fly",
]

CONFIDENCE_THRESHOLD = 0.70
CONFIDENCE_MARGIN = 0.12

# Set to True to temporarily disable the Gemini Vision leaf check (e.g. for testing the CNN model's "Others" class)
DISABLE_LEAF_VALIDATION = True

DISEASE_INFO = {
    "Black Veevil": {
        "severity": "High",
        "description": "The Rhinoceros Beetle (Black Weevil) bores into the crown of coconut palms, causing V-shaped cuts in fronds and weakening the tree severely.",
        "symptoms": ["V-shaped cuts in young fronds", "Holes in leaf base", "Wilting of central shoot", "Dark tunnels in trunk"],
        "treatment": [
            "Apply Naphthalene balls (5–6 per palm) into the crown region",
            "Use Carbaryl 50% WP dust (50g/palm) into leaf axils",
            "Remove and destroy heavily infested palms",
            "Apply Chlorpyrifos 0.05% solution into bore holes",
            "Set up light traps to monitor adult beetles",
        ],
        "prevention": [
            "Keep farm clean — remove dead wood and decaying matter",
            "Apply sand + Sevidol mixture into crown as preventive",
            "Regular inspection every 2–3 months",
        ],
        "color": "#8B0000",
    },
    "Caterpillar": {
        "severity": "Medium",
        "description": "Caterpillar infestations (primarily Opisina arenosella) cause skeletonized fronds by feeding on leaf tissue, reducing photosynthesis and yield.",
        "symptoms": ["Skeletonized and dried fronds", "Webbing on leaf underside", "Brown papery leaves", "Visible caterpillars and pupae"],
        "treatment": [
            "Spray Monocrotophos 1.6ml/L or Quinalphos 2ml/L on affected fronds",
            "Apply Bacillus thuringiensis (Bt) biological insecticide",
            "Release Goniozus nephantidis (biological control agent)",
            "Remove and burn heavily infested fronds",
        ],
        "prevention": [
            "Regular monitoring during dry seasons",
            "Maintain field hygiene",
            "Encourage natural predators (birds, parasitoids)",
        ],
        "color": "#8B4513",
    },
    "Red Veevil": {
        "severity": "Critical",
        "description": "The Red Palm Weevil (Rhynchophorus ferrugineus) is the most destructive coconut pest — it bores into the stem, causing internal rotting and palm death.",
        "symptoms": ["Crown wilting and drooping", "Foul smell from trunk", "Liquid oozing from stem", "Chewing sounds from trunk", "Tunnels visible when cut"],
        "treatment": [
            "Trunk injection with Monocrotophos 10ml + water 100ml",
            "Apply Chlorpyrifos 20 EC at 5ml/L into bore holes",
            "Use pheromone traps (Ferrugineol) for mass trapping",
            "Remove and destroy severely infested palms immediately",
            "Report to local agriculture department — notifiable pest",
        ],
        "prevention": [
            "Apply Chlorpyrifos paste on pruning wounds immediately",
            "Set up pheromone traps (1 per 4 hectares)",
            "Avoid injuring the palm trunk",
            "Early detection via regular inspections",
        ],
        "color": "#CC0000",
    },
    "White Fly": {
        "severity": "Low",
        "description": "Whiteflies (Aleurodicus dispersus) suck sap from leaves, causing yellowing, sooty mould growth, and reduced photosynthesis.",
        "symptoms": ["Yellowing and chlorotic leaves", "Tiny white insects on leaf underside", "Sticky honeydew deposits", "Black sooty mould on leaves"],
        "treatment": [
            "Spray Neem oil (5ml/L) on leaf undersides",
            "Apply Imidacloprid 0.3ml/L as a foliar spray",
            "Use Yellow sticky traps to monitor and trap adults",
            "Wash leaves with water to reduce sooty mould",
        ],
        "prevention": [
            "Avoid excess nitrogen fertilizer (promotes soft growth)",
            "Maintain adequate spacing for air circulation",
            "Introduce Encarsia formosa (biological control)",
        ],
        "color": "#B8860B",
    },
    "Good Leaves": {
        "severity": "None",
        "description": "The coconut palm appears healthy with no signs of disease or pest infestation.",
        "symptoms": ["Green and vigorous fronds", "No visible damage", "Normal growth pattern"],
        "treatment": [
            "Continue regular fertilization schedule",
            "Maintain proper irrigation",
            "Inspect periodically for early pest signs",
        ],
        "prevention": [
            "Apply NPK fertilizer as recommended",
            "Ensure proper drainage",
            "Regular crown cleaning",
        ],
        "color": "#2E7D32",
    },
    "Others": {
        "severity": "Low",
        "description": "The image shows a leaf or object that is not a coconut leaf or does not match any known diseases.",
        "symptoms": ["Unrecognized features", "Non-coconut shapes", "Soil, grass, or background objects"],
        "treatment": [
            "Ensure the image contains a clear close-up of a coconut leaf",
            "Try scanning again with better lighting and focus"
        ],
        "prevention": [
            "Maintain crop monitoring",
            "Consult agricultural extension services if symptoms look unusual"
        ],
        "color": "#607D8B",
    },
}

# ── Model loading ─────────────────────────────────────────────────────────────
model = None
MODEL_PATH = Path(__file__).parent.parent / "mobilenetv2.keras"
INPUT_SIZE = (128, 128)   # will be overridden after model loads
IS_SIGMOID_MODEL = False


def load_model():
    """Load the Keras model at startup."""
    global model, INPUT_SIZE, IS_SIGMOID_MODEL
    
    # Setup custom objects for MobileNetV2 compatibility
    custom_objs = {}
    try:
        from tensorflow.keras.applications.mobilenet_v2 import preprocess_input as tf_preprocess
        custom_objs['preprocess_input'] = tf_preprocess
    except Exception:
        try:
            from keras.applications.mobilenet_v2 import preprocess_input as keras_preprocess
            custom_objs['preprocess_input'] = keras_preprocess
        except Exception:
            pass

    try:
        import tensorflow as tf
        logger.info(f"Loading model from {MODEL_PATH} using TensorFlow...")
        # Some TensorFlow installations may not expose `tf.keras`. Attempt
        # to load via tf.keras first, then fall back to standalone `keras`.
        if hasattr(tf, "keras"):
            model = tf.keras.models.load_model(str(MODEL_PATH), custom_objects=custom_objs, safe_mode=False)
            shape = model.input_shape        # (None, H, W, C)
            INPUT_SIZE = (shape[1], shape[2])
            
            # Detect activation
            try:
                last_layer = model.layers[-1]
                act_name = getattr(last_layer.activation, "__name__", "").lower()
                IS_SIGMOID_MODEL = "sigmoid" in act_name
                logger.info(f"✅ Model loaded (tf.keras) — input size: {INPUT_SIZE}, activation: {act_name}")
            except Exception as act_err:
                logger.warning(f"Could not determine model activation: {act_err}")
        else:
            raise AttributeError("tensorflow has no attribute 'keras'")
    except Exception as e:
        # Fallback: try standalone `keras` package
        try:
            import keras as _keras
            logger.info(f"Loading model from {MODEL_PATH} using standalone Keras as fallback...")
            model = _keras.models.load_model(str(MODEL_PATH), custom_objects=custom_objs, safe_mode=False)
            shape = model.input_shape
            INPUT_SIZE = (shape[1], shape[2])
            
            # Detect activation
            try:
                last_layer = model.layers[-1]
                act_name = getattr(last_layer.activation, "__name__", "").lower()
                IS_SIGMOID_MODEL = "sigmoid" in act_name
                logger.info(f"✅ Model loaded (keras) — input size: {INPUT_SIZE}, activation: {act_name}")
            except Exception as act_err:
                logger.warning(f"Could not determine model activation: {act_err}")
        except Exception as e2:
            logger.error(f"❌ Model load failed: {e}; fallback keras error: {e2}")
            model = None


@app.on_event("startup")
async def startup_event():
    load_model()
    if GEMINI_API_KEY:
        os.environ["GOOGLE_API_KEY"] = GEMINI_API_KEY
        genai.configure(api_key=GEMINI_API_KEY)
        logger.info("✅ Gemini API configured")
    else:
        logger.warning("⚠️  GEMINI_API_KEY not set — chat endpoint will return fallback advice")


# ── Utility ───────────────────────────────────────────────────────────────────

def preprocess_image(image_bytes: bytes) -> np.ndarray:
    """Load image bytes, resize, keep [0,255] range, add batch dim."""
    image = Image.open(io.BytesIO(image_bytes)).convert("RGB")
    image = image.resize(INPUT_SIZE, Image.LANCZOS)
    arr = np.array(image, dtype=np.float32)
    return np.expand_dims(arr, axis=0)   # (1, H, W, 3)


# ── Helpers ──────────────────────────────────────────────────────────────────
def match_disease_from_text(text: str) -> str | None:
    """Try to map free-form text to one of the known disease keys.

    Simple case-insensitive substring matching over class labels and a
    small synonym set. Returns the matched key or None.
    """
    if not text:
        return None
    s = text.lower()

    # simple synonyms or keywords that commonly appear in farmer queries
    synonyms = {
        "black weevil": ["rhinoceros", "black weevil", "weevil"],
        "caterpillar": ["caterpillar", "opisina", "skeletonized", "borer"],
        "red weevil": ["red weevil", "palm weevil", "rhynchophorus", "ferrugineus"],
        "white fly": ["whitefly", "white fly", "aleurodicus", "sooty mould", "sooty mold"],
        "good leaves": ["healthy", "good leaves", "no disease", "no pest"],
    }

    for key, keys in synonyms.items():
        for kw in keys:
            if kw in s:
                # return canonical label capitalised as in DISEASE_INFO
                for label in CLASS_LABELS:
                    if label.lower().startswith(key.split()[0]):
                        return label
                return key.title()

    # fallback: check label tokens directly
    for label in CLASS_LABELS:
        if label.lower() in s or all(tok in s for tok in label.lower().split()):
            return label

    return None


# ── Pydantic models ───────────────────────────────────────────────────────────

class ChatRequest(BaseModel):
    message: str
    disease_context: str | None = None
    chat_history: list[dict] | None = None
    language: str = "en"  # "en", "si" (Sinhala), "ta" (Tamil)


# ── Endpoints ─────────────────────────────────────────────────────────────────

@app.get("/health")
async def health_check():
    return {
        "status": "ok",
        "model_loaded": model is not None,
        "gemini_configured": bool(GEMINI_API_KEY),
        "classes": CLASS_LABELS,
    }


def is_leaf_image(image_bytes: bytes) -> tuple[bool, str]:
    """Use Gemini Vision to check if the uploaded image is actually a leaf or tree.

    Returns:
        (is_leaf, explanation)
    """
    if DISABLE_LEAF_VALIDATION:
        return True, "Gemini leaf validation temporarily disabled."

    if not GEMINI_API_KEY:
        # If Gemini is not configured, skip the validation check
        return True, "Gemini API key not set; skipping image validation check."

    try:
        # Load image with PIL
        image = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        
        # Determine the best available Gemini model from list of models we verified earlier
        candidate_models = [
            "models/gemini-2.5-flash",
            "models/gemini-2.0-flash",
            "models/gemini-flash-latest",
        ]
        
        model = None
        for mname in candidate_models:
            try:
                model = genai.GenerativeModel(model_name=mname)
                break
            except Exception:
                continue

        if model is None:
            return True, "No Gemini vision model could be loaded; skipping image check."

        prompt = (
            "Analyze this image. Is it a close-up photograph of a plant leaf, a tree leaf, or a coconut palm leaf? "
            "Respond with exactly 'YES' or 'NO' as the very first word of your response, followed by a 1-sentence explanation. "
            "If the leaf is just a small detail, a silhouette, a background tree branch, a drawing, text on a page, or an unrelated object (like a book, wall, person, or floor), respond with 'NO'."
        )
        response = model.generate_content([image, prompt])
        res_text = response.text.strip()
        logger.info(f"Gemini leaf validation response: {res_text}")
        
        is_leaf = res_text.upper().startswith("YES")
        return is_leaf, res_text
    except Exception as e:
        err_msg = str(e)
        logger.error(f"Gemini leaf validation failed with error: {err_msg}")
        # On API failure, return True to not disrupt app usage, but mark it as a bypass
        return True, f"Bypassed: {err_msg}"


@app.post("/predict")
async def predict(file: UploadFile = File(...)):
    """Classify a coconut leaf image.

    Returns:
        disease, confidence, severity, description, symptoms, treatment, prevention
    """
    if model is None:
        raise HTTPException(status_code=503, detail="Model not loaded — check server logs")

    # Log upload metadata for debugging
    logger.info(f"Predict upload: filename={file.filename} content_type={file.content_type}")

    try:
        image_bytes = await file.read()
        logger.info(f"Uploaded file size: {len(image_bytes)} bytes")
        try:
            # Validate image by attempting to open
            Image.open(io.BytesIO(image_bytes)).verify()
        except Exception as img_err:
            logger.error(f"Uploaded file is not a valid image: {img_err}")
            raise HTTPException(status_code=400, detail="Uploaded file could not be parsed as an image")
        
        # ── Step 1: Gemini Vision Validation ────────────────────────────────── # This implementation is set to false for now
        is_leaf, explanation = is_leaf_image(image_bytes)
        gemini_bypass_error = None

        if not is_leaf:
            logger.info("Image rejected by Gemini leaf validation check.")
            # Remove YES/NO prefix from explanation if it exists to make it clean
            clean_explanation = explanation
            if clean_explanation.upper().startswith("NO"):
                clean_explanation = clean_explanation[2:].strip(",. ")
            
            # Return a response indicating it's not a leaf
            return {
                "disease": "Unrelated Image",
                "confidence": 0.0,
                "is_confident": False,
                "severity": "None",
                "color": "#607D8B",
                "description": "The uploaded image does not appear to be a leaf.",
                "symptoms": [],
                "treatment": [],
                "prevention": [],
                "class_probabilities": {label: 0.0 for label in CLASS_LABELS},
                "message": f"This image does not appear to be a leaf: {clean_explanation}. Please upload a clear leaf image focusing on the affected area."
            }

        # Check if the Gemini validation check was bypassed due to an API error
        if explanation.startswith("Bypassed:"):
            gemini_bypass_error = explanation.replace("Bypassed:", "").strip()

        input_tensor = preprocess_image(image_bytes)

        # Call predict on the loaded Keras model instance directly. The model
        # object will be a Keras Model regardless of whether it was loaded via
        # tf.keras or the standalone keras package.
        predictions = model.predict(input_tensor, verbose=0)  # (1, 5)
        predicted_idx = int(np.argmax(predictions[0]))
        confidence = float(np.max(predictions[0]))
        disease = CLASS_LABELS[predicted_idx]
        info = DISEASE_INFO.get(disease, {})

        # Build per-class probabilities
        class_probs = {
            CLASS_LABELS[i]: round(float(predictions[0][i]) * 100, 2)
            for i in range(len(CLASS_LABELS))
        }

        # If the model is not confident enough, tell the client the image
        # does not closely match the trained diseases so they can act accordingly.
        confidence_pct = round(confidence * 100, 2)
        
        if IS_SIGMOID_MODEL:
            # For sigmoid (independent probabilities), confidence is the score of the predicted class.
            # We determine is_confident simply by checking if it crosses the threshold.
            is_confident = confidence >= CONFIDENCE_THRESHOLD
        else:
            # For softmax, we enforce the relative margin check
            sorted_probs = sorted(predictions[0], reverse=True)
            second_best = float(sorted_probs[1])
            is_confident = confidence >= CONFIDENCE_THRESHOLD and (confidence - second_best) >= CONFIDENCE_MARGIN

        result = {
            "disease": disease,
            "confidence": confidence_pct,
            "is_confident": is_confident,
            "severity": info.get("severity", "Unknown"),
            "color": info.get("color", "#607D8B"),
            "description": info.get("description", ""),
            "symptoms": info.get("symptoms", []),
            "treatment": info.get("treatment", []),
            "prevention": info.get("prevention", []),
            "class_probabilities": class_probs,
        }
        
        if gemini_bypass_error:
            # Check if it is a quota/rate limit error (429)
            if "429" in gemini_bypass_error or "quota" in gemini_bypass_error.lower():
                result["message"] = (
                    "⚠️ Gemini leaf validation failed: API Rate Limit/Quota Exceeded.\n"
                    "Prediction fell back to the CNN model, which may show inaccurate results for non-leaf images."
                )
            else:
                result["message"] = (
                    f"⚠️ Gemini leaf validation bypassed due to API error: {gemini_bypass_error}.\n"
                    "Prediction fell back to the CNN model."
                )
        elif not is_confident:
            result["message"] = (
                "The uploaded image does not closely match the diseases this model was trained on. "
                f"Trained classes: {', '.join(CLASS_LABELS)}. Please upload a clearer image focusing on the affected area or consult your local agricultural extension officer."
            )

        return result

    except Exception as e:
        logger.error(f"Prediction error: {e}")
        raise HTTPException(status_code=500, detail=f"Prediction failed: {str(e)}")


@app.post("/chat")
async def chat(request: ChatRequest):
    """Send a message to the Gemini chatbot with optional disease context.

    Returns:
        AI-generated treatment and care advice as text.
    """
    explicit_disease = request.disease_context or match_disease_from_text(request.message)

    # If Gemini is not configured, fall back to local disease knowledge or a clear scope message.
    if not GEMINI_API_KEY:
        if explicit_disease and explicit_disease in DISEASE_INFO:
            info = DISEASE_INFO[explicit_disease]
            treatment_text = "\n".join(f"• {t}" for t in info.get("treatment", []))
            prevention_text = "\n".join(f"• {p}" for p in info.get("prevention", []))
            response_text = (
                f"**{explicit_disease} — Treatment Guide**\n\n"
                f"{info.get('description', '')}\n\n"
                f"**Recommended Treatments:**\n{treatment_text}\n\n"
                f"**Prevention Tips:**\n{prevention_text}"
            )
            return {"response": response_text, "source": "local"}

        return {
            "response": (
                "This chatbot is designed to identify and give treatment guidance for the following: "
                f"{', '.join(CLASS_LABELS)}.\n\nIf your question is about one of these, please mention the disease name or upload a clear picture of the affected leaf. "
                "If the issue is different, please consult your local agricultural extension officer."
            ),
            "source": "offline",
        }

    # Build a language-specific system prompt
    language_map = {
        "si": {
            "title": "CocoBot",
            "role": "ඔබ කොකෝබට ය - ශ්‍රී ලංකා ගොවිතැනිකයින්ගේ සඳහා විශේෂ කෘෂි සහාය ලබන්නයි។",
            "diseases": ", ".join(CLASS_LABELS),
            "instruction": (
                "නිර්දේශ:\n"
                f"- පරිශිලිතයි අවම්: {', '.join(CLASS_LABELS)} ඔබ සඳහා ඔබ නිශ්චිතයි\n"
                "- පිළිතුර සිංහල භාෂාවෙන් දෙන්න\n"
                "- ඔබ ගැටලුව හඳුනා ගැනීමට නොහැකි නම්, පින්තුරයක් උඩුගත කරන ලෙස ඉල්ලා සිටින්න\n"
                "- සරල භාෂාව භාවිතා කරන්න ගොවිතැනිකයින්ට තේරුමු විය හැකි ලෙස"
            )
        },
        "ta": {
            "title": "CocoBot",
            "role": "நீங்கள் CocoBot - இலங்கையின் தென்னை விவசாயிகளுக்கான விவசாய।",
            "diseases": ", ".join(CLASS_LABELS),
            "instruction": (
                "வழிகாட்டல்:\n"
                f"- நோயின் பெயர் {', '.join(CLASS_LABELS)} நிறுத்தப் போனால் சிகிச்சை அறிவுரை வழங்கவும்\n"
                "- தமிழ் மொழியில் பதிலளிக்கவும்\n"
                "- நோயை அடையாளம் காண முடியாவிட்டால், படத்தை பதிவேற்றுமாறு கேளுங்கள்\n"
                "- விவசாயிகள் புரிந்துகொள்ள எளிய மொழி பயன்படுத்தவும்"
            )
        },
        "en": {
            "title": "CocoBot",
            "role": "expert agricultural assistant specialising in coconut palm diseases and care for Sri Lankan farmers",
            "diseases": ", ".join(CLASS_LABELS),
            "instruction": (
                "Guidelines:\n"
                f"- If user mentions: {', '.join(CLASS_LABELS)}, provide treatment steps and doses\n"
                "- Respond in English\n"
                "- If unsure, ask for a photo of the affected leaf\n"
                "- Use simple language suitable for farmers and limit to 2-4 paragraphs"
            )
        }
    }

    lang_config = language_map.get(request.language, language_map["en"])

    system_prompt = f"""You are {lang_config['title']}, an {lang_config['role']}.

{lang_config['instruction']}

Keep responses concise and actionable."""

    try:
        # Try a list of candidate models until one succeeds. Different
        # Google Generative AI accounts / client versions expose different
        # model names; attempt several sensible fallbacks.
        candidate_models = [
            "models/gemini-2.5-flash",
            "models/gemini-2.5-pro",
            "models/gemini-2.0-flash",
            "models/gemini-flash-latest",
            "models/gemini-pro-latest",
        ]
        gem_model = None
        last_err = None
        for mname in candidate_models:
            try:
                gem_model = genai.GenerativeModel(model_name=mname, system_instruction=system_prompt)
                logger.info(f"Using Gemini model: {mname}")
                break
            except Exception as ex:
                last_err = ex

        if gem_model is None:
            # Try to discover available models if the client provides a listing
            try:
                models = []
                if hasattr(genai, "list_models"):
                    models = [m.get("name") for m in genai.list_models() or []]
                elif hasattr(genai, "Model") and hasattr(genai.Model, "list"):
                    models = [m.name for m in genai.Model.list() or []]

                logger.info(f"Available models: {models}")
                # pick the first available model as a last resort
                if models:
                    gem_model = genai.GenerativeModel(model_name=models[0], system_instruction=system_prompt)
                    logger.info(f"Falling back to discovered model: {models[0]}")
                else:
                    raise last_err or RuntimeError("No Gemini model could be instantiated")
            except Exception as ex2:
                logger.error(f"Model discovery failed: {ex2}")
                raise last_err or ex2

        history = []
        if request.chat_history:
            for msg in request.chat_history[-6:]:
                role = "user" if msg.get("role") == "user" else "model"
                history.append({"role": role, "parts": [msg.get("content", "")]})

        user_prompt = request.message
        if explicit_disease and explicit_disease in DISEASE_INFO:
            user_prompt = (
                f"{request.message}\n\nNote: the likely disease mentioned is '{explicit_disease}'. "
                "If you are confident, answer with the most relevant treatment and prevention advice. "
                "Otherwise ask the user for a clear leaf photo or more symptoms."
            )

        chat_session = gem_model.start_chat(history=history)
        response = chat_session.send_message(user_prompt)

        return {"response": response.text, "source": "gemini"}

    except Exception as e:
        logger.error(f"Chat error: {e}")
        # Graceful fallback emphasising bot scope
        return {
            "response": (
                "Sorry, I couldn't reach the AI assistant right now. This chatbot is designed to identify: "
                f"{', '.join(CLASS_LABELS)}. Please upload a clear image of the affected leaf or consult your local agricultural extension officer."
            ),
            "source": "fallback",
            "error": str(e),
        }
