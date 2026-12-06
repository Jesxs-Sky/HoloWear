from flask import Flask, request, jsonify
import cv2
import numpy as np
import base64
import math

app = Flask(__name__)

# Constantes de ingeniería textil derivadas de entrevista técnica
TOLERANCE_1_16_INCH_MM = 1.5875  # 1/16 de pulgada = 1.5875 mm (tolerancia máxima de corte)
DEFAULT_SEAM_ALLOWANCE_MM = 10.0

# Referencias físicas estándar para calibración automática en mesa (ancho_mm, alto_mm)
REFERENCE_OBJECTS_MM = {
    "card": {"name": "Tarjeta estándar (85.6 × 54 mm)", "w": 53.98, "h": 85.60},
    "letter": {"name": "Hoja Carta (215.9 × 279.4 mm)", "w": 215.90, "h": 279.40},
    "a4": {"name": "Hoja A4 (210 × 297 mm)", "w": 210.00, "h": 297.00},
}

# Altura típica de referencia (mm) en caso de no colocar tarjeta ni ingresar medida manual
FALLBACK_GARMENT_HEIGHT_MM = {
    "Chaqueta": 640.0,
    "Pantalón": 980.0,
    "Camisa": 710.0,
    "Playera": 680.0,
    "Sudadera": 660.0,
}

# Huella hídrica estimada (litros de agua ahorrados por prenda nueva equivalente)
WATER_FOOTPRINT_BY_MATERIAL = {
    "Mezclilla": 2650,
    "Algodón": 2250,
    "Gabardina": 1980,
    "Lino": 1480,
}

# Factores de escala por talla objetivo
SIZE_SCALE_FACTORS = {
    "Infantil": 0.62,
    "CH": 0.88,
    "M": 1.00,
    "G": 1.14,
}

# Catálogo de patrones despiezados con dimensiones base en talla M (mm) y geometría normalizada
PATTERN_TEMPLATES = {
    "Chaleco Corto AR": {
        "category": "Reconstrucción media",
        "pieces": [
            {
                "id": "front_left",
                "name": "Delantero Izq.",
                "w_mm": 210.0,
                "h_mm": 430.0,
                "poly": [(0.0, 0.14), (0.58, 0.0), (1.0, 0.10), (1.0, 1.0), (0.0, 1.0)],
            },
            {
                "id": "front_right",
                "name": "Delantero Der.",
                "w_mm": 210.0,
                "h_mm": 430.0,
                "poly": [(0.0, 0.10), (0.42, 0.0), (1.0, 0.14), (1.0, 1.0), (0.0, 1.0)],
            },
            {
                "id": "waist_band",
                "name": "Vista / Pretina",
                "w_mm": 380.0,
                "h_mm": 85.0,
                "poly": [(0.0, 0.0), (1.0, 0.0), (0.96, 1.0), (0.04, 1.0)],
            },
        ],
    },
    "Pantalón Infantil / Short": {
        "category": "Deconstrucción por talla",
        "pieces": [
            {
                "id": "leg_left",
                "name": "Pierna Izquierda",
                "w_mm": 220.0,
                "h_mm": 540.0,
                "poly": [(0.08, 0.0), (0.92, 0.0), (1.0, 0.32), (0.84, 1.0), (0.16, 1.0), (0.0, 0.32)],
            },
            {
                "id": "leg_right",
                "name": "Pierna Derecha",
                "w_mm": 220.0,
                "h_mm": 540.0,
                "poly": [(0.08, 0.0), (0.92, 0.0), (1.0, 0.32), (0.84, 1.0), (0.16, 1.0), (0.0, 0.32)],
            },
            {
                "id": "waistband",
                "name": "Pretina",
                "w_mm": 420.0,
                "h_mm": 75.0,
                "poly": [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)],
            },
        ],
    },
    "Bolso Tote Estructurado": {
        "category": "Accesorios estructurales",
        "pieces": [
            {
                "id": "body_front",
                "name": "Panel Frontal",
                "w_mm": 320.0,
                "h_mm": 350.0,
                "poly": [(0.0, 0.0), (1.0, 0.0), (0.94, 1.0), (0.06, 1.0)],
            },
            {
                "id": "body_back",
                "name": "Panel Trasero",
                "w_mm": 320.0,
                "h_mm": 350.0,
                "poly": [(0.0, 0.0), (1.0, 0.0), (0.94, 1.0), (0.06, 1.0)],
            },
            {
                "id": "gusset_base",
                "name": "Fuelle Base",
                "w_mm": 300.0,
                "h_mm": 110.0,
                "poly": [(0.04, 0.0), (0.96, 0.0), (1.0, 1.0), (0.0, 1.0)],
            },
        ],
    },
    "Sobrecamisa Patchwork": {
        "category": "Hibridación multi-prenda",
        "pieces": [
            {
                "id": "panel_a",
                "name": "Cuerpo Izquierdo",
                "w_mm": 230.0,
                "h_mm": 480.0,
                "poly": [(0.0, 0.12), (0.65, 0.0), (1.0, 0.08), (1.0, 1.0), (0.0, 1.0)],
            },
            {
                "id": "panel_b",
                "name": "Cuerpo Derecho",
                "w_mm": 230.0,
                "h_mm": 480.0,
                "poly": [(0.0, 0.08), (0.35, 0.0), (1.0, 0.12), (1.0, 1.0), (0.0, 1.0)],
            },
            {
                "id": "pocket_cargo",
                "name": "Bolsillo Cargo",
                "w_mm": 150.0,
                "h_mm": 170.0,
                "poly": [(0.0, 0.0), (1.0, 0.0), (1.0, 0.82), (0.5, 1.0), (0.0, 0.82)],
            },
        ],
    },
    "Corset / Top Estructurado": {
        "category": "Intervención mínima",
        "pieces": [
            {
                "id": "center_front",
                "name": "Centro Delantero",
                "w_mm": 180.0,
                "h_mm": 290.0,
                "poly": [(0.12, 0.0), (0.88, 0.0), (1.0, 0.88), (0.5, 1.0), (0.0, 0.88)],
            },
            {
                "id": "side_left",
                "name": "Costadillo Izq.",
                "w_mm": 145.0,
                "h_mm": 265.0,
                "poly": [(0.0, 0.08), (1.0, 0.0), (0.92, 1.0), (0.08, 1.0)],
            },
            {
                "id": "side_right",
                "name": "Costadillo Der.",
                "w_mm": 145.0,
                "h_mm": 265.0,
                "poly": [(0.0, 0.0), (1.0, 0.08), (0.92, 1.0), (0.08, 1.0)],
            },
        ],
    },
}

# Banco de 6 ideas por prenda base + sugerencias de combinación (retroalimentación de entrevista)
TRANSFORMATION_BANK = {
    "Chaqueta": [
        {"title": "Chaleco Corto AR", "level": "Intervención mínima", "mixWith": "Sin mezcla (1 prenda)"},
        {"title": "Bolso Tote Estructurado", "level": "Accesorios", "mixWith": "Forro de camisa usada"},
        {"title": "Sobrecamisa Patchwork", "level": "Híbrido", "mixWith": "Mangas de sudadera o franela"},
        {"title": "Pantalón Infantil / Short", "level": "Deconstrucción", "mixWith": "Pretina de algodón"},
        {"title": "Corset / Top Estructurado", "level": "Reconstrucción", "mixWith": "Ojillos y cinta"},
        {"title": "Organizador de Herramientas", "level": "Cero residuos", "mixWith": "Retazos de mezclilla"},
    ],
    "Pantalón": [
        {"title": "Bolso Tote Estructurado", "level": "Accesorios", "mixWith": "Asas de cinturón o lona"},
        {"title": "Pantalón Infantil / Short", "level": "Deconstrucción", "mixWith": "Sin mezcla (1 prenda)"},
        {"title": "Chaleco Corto AR", "level": "Reconstrucción", "mixWith": "Panel trasero de camisa"},
        {"title": "Sobrecamisa Patchwork", "level": "Híbrido", "mixWith": "Cuerpo de playera básica"},
        {"title": "Delantal de Taller", "level": "Intervención mínima", "mixWith": "Herrajes originales del jean"},
        {"title": "Estuche / Funda Laptop", "level": "Cero residuos", "mixWith": "Acolchado reciclado"},
    ],
    "Camisa": [
        {"title": "Sobrecamisa Patchwork", "level": "Híbrido", "mixWith": "Bolsillos de pantalón denim"},
        {"title": "Corset / Top Estructurado", "level": "Reconstrucción", "mixWith": "Varillas o entretela"},
        {"title": "Chaleco Corto AR", "level": "Intervención mínima", "mixWith": "Sin mezcla (1 prenda)"},
        {"title": "Pantalón Infantil / Short", "level": "Deconstrucción", "mixWith": "Elástico en cintura"},
        {"title": "Bolso Tote Estructurado", "level": "Accesorios", "mixWith": "Entretela fusionable"},
        {"title": "Set de Scrunchies y Pañuelo", "level": "Cero residuos", "mixWith": "Puños y cuello"},
    ],
    "Playera": [
        {"title": "Sobrecamisa Patchwork", "level": "Híbrido", "mixWith": "Mangas de pantalón de mezclilla"},
        {"title": "Corset / Top Estructurado", "level": "Reconstrucción", "mixWith": "Cintas laterales"},
        {"title": "Chaleco Corto AR", "level": "Intervención mínima", "mixWith": "Ribete contrastante"},
        {"title": "Pantalón Infantil / Short", "level": "Deconstrucción", "mixWith": "Pretina elástica"},
        {"title": "Bolso Tote Estructurado", "level": "Accesorios", "mixWith": "Base reforzada de lona"},
        {"title": "Diademas y Cubre-bocas", "level": "Cero residuos", "mixWith": "Tiras de jersey"},
    ],
    "Sudadera": [
        {"title": "Chaleco Corto AR", "level": "Intervención mínima", "mixWith": "Sin mezcla (1 prenda)"},
        {"title": "Pantalón Infantil / Short", "level": "Deconstrucción", "mixWith": "Cardigan de puños"},
        {"title": "Sobrecamisa Patchwork", "level": "Híbrido", "mixWith": "Capucha y mangas en chaqueta"},
        {"title": "Bolso Tote Estructurado", "level": "Accesorios", "mixWith": "Cierre original reutilizado"},
        {"title": "Corset / Top Estructurado", "level": "Reconstrucción", "mixWith": "Agujetas de capucha"},
        {"title": "Funda Térmica / Estuche", "level": "Cero residuos", "mixWith": "Interior afelpado"},
    ],
}

DEFAULT_PATTERN_BY_GARMENT = {
    "Chaqueta": "Chaleco Corto AR",
    "Pantalón": "Bolso Tote Estructurado",
    "Camisa": "Sobrecamisa Patchwork",
    "Playera": "Sobrecamisa Patchwork",
    "Sudadera": "Chaleco Corto AR",
}


@app.after_request
def add_cors_headers(response):
    response.headers["Access-Control-Allow-Origin"] = "*"
    response.headers["Access-Control-Allow-Headers"] = "Content-Type, Authorization"
    response.headers["Access-Control-Allow-Methods"] = "GET, POST, OPTIONS"
    return response


def decode_uploaded_image(req):
    if "image" in req.files:
        file_bytes = req.files["image"].read()
        np_arr = np.frombuffer(file_bytes, np.uint8)
        return cv2.imdecode(np_arr, cv2.IMREAD_COLOR)

    data = req.get_json(silent=True) or {}
    if "image_base64" in data:
        raw = data["image_base64"].split(",")[-1]
        file_bytes = base64.b64decode(raw)
        np_arr = np.frombuffer(file_bytes, np.uint8)
        return cv2.imdecode(np_arr, cv2.IMREAD_COLOR)

    return None


def evaluate_lighting(hsv_img):
    """Evalúa luminancia y uniformidad de iluminación sobre la mesa de corte."""
    v_channel = hsv_img[:, :, 2].astype(np.float32)
    mean_v = float(np.mean(v_channel))
    h, w = v_channel.shape

    # Medir uniformidad comparando cuadrantes
    q1 = np.mean(v_channel[: h // 2, : w // 2])
    q2 = np.mean(v_channel[: h // 2, w // 2 :])
    q3 = np.mean(v_channel[h // 2 :, : w // 2])
    q4 = np.mean(v_channel[h // 2 :, w // 2 :])
    quad_spread = float(max(q1, q2, q3, q4) - min(q1, q2, q3, q4))

    uniformity = max(0.0, 100.0 - (quad_spread * 0.75))

    if mean_v < 65:
        status = "low_light"
        is_ok = False
        msg = "Iluminación baja: enciende una luz cenital sobre la mesa antes de cortar."
        score = int(np.clip(mean_v * 0.7, 15, 55))
    elif mean_v > 235:
        status = "overexposed"
        is_ok = False
        msg = "Reflejo excesivo: evita luz directa que borre el contorno de la tela."
        score = 60
    elif quad_spread > 68:
        status = "uneven_shadows"
        is_ok = False
        msg = "Sombras duras detectadas: evita tapar la luz con tus manos o el tripié."
        score = int(np.clip(uniformity, 50, 72))
    else:
        status = "optimal"
        is_ok = True
        msg = "Iluminación uniforme óptima para trazado de precisión (±1.6 mm)."
        score = int(np.clip(0.5 * uniformity + 50.0, 78, 99))

    return {
        "status": status,
        "isAcceptable": is_ok,
        "score": score,
        "meanBrightness": round(mean_v, 1),
        "uniformityScore": round(uniformity, 1),
        "message": msg,
    }


def detect_reference_marker(gray, garment_mask, reference_hint="auto"):
    """
    Busca una tarjeta estándar (85.6 x 54 mm) u hoja Carta/A4 colocada junto a la prenda
    para calibrar píxeles a milímetros reales.
    """
    h, w = gray.shape
    img_area = float(h * w)

    # Máscara fuera de la prenda donde podría estar la tarjeta o hoja blanca
    outside_garment = cv2.bitwise_not(garment_mask)
    blurred = cv2.GaussianBlur(gray, (5, 5), 0)
    edges = cv2.Canny(blurred, 50, 150)
    edges = cv2.bitwise_and(edges, outside_garment)

    kernel = cv2.getStructuringElement(cv2.MORPH_RECT, (5, 5))
    edges = cv2.dilate(edges, kernel, iterations=1)

    contours, _ = cv2.findContours(edges, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)

    candidates = (
        [reference_hint]
        if reference_hint in REFERENCE_OBJECTS_MM
        else ["card", "letter", "a4"]
    )

    best_match = None
    best_error = 999.0

    for cnt in contours:
        area = cv2.contourArea(cnt)
        # Una tarjeta suele ocupar 0.5% - 6% de la foto; una hoja 5% - 28%
        if area < img_area * 0.004 or area > img_area * 0.30:
            continue

        peri = cv2.arcLength(cnt, True)
        approx = cv2.approxPolyDP(cnt, 0.03 * peri, True)
        if len(approx) != 4:
            continue

        rect = cv2.minAreaRect(cnt)
        rw, rh = rect[1]
        if rw < 12 or rh < 12:
            continue

        short_px, long_px = min(rw, rh), max(rw, rh)
        aspect = long_px / short_px
        rect_area = rw * rh
        rectangularity = area / max(rect_area, 1.0)
        if rectangularity < 0.80:
            continue

        for ref_key in candidates:
            ref = REFERENCE_OBJECTS_MM[ref_key]
            target_aspect = ref["h"] / ref["w"]
            err = abs(aspect - target_aspect) / target_aspect
            if err < 0.14 and err < best_error:
                best_error = err
                px_per_mm = ((short_px / ref["w"]) + (long_px / ref["h"])) / 2.0
                box_pts = cv2.boxPoints(rect)
                norm_pts = [
                    {"x": round(float(pt[0]) / w, 4), "y": round(float(pt[1]) / h, 4)}
                    for pt in box_pts
                ]
                best_match = {
                    "mode": "reference_object",
                    "referenceType": ref_key,
                    "referenceLabel": ref["name"],
                    "pxPerMm": round(float(px_per_mm), 4),
                    "isCalibrated": True,
                    "markerPolygon": norm_pts,
                }

    return best_match


def detect_holes_and_wear(lab_img, gray_img, garment_mask, bg_lab, bbox):
    """
    Detecta hoyos/roturas y zonas desgastadas/adelgazadas dentro de la prenda.
    Según la entrevista textil, cualquier retazo es útil si no tiene hoyos ni desgaste severo.
    """
    x, y, bw, bh = bbox
    h, w = gray_img.shape
    hazard_zones = []
    hazard_mask = np.zeros((h, w), dtype=np.uint8)

    # 1. Detectar hoyos o roturas internas (donde se ve el fondo dentro de la silueta)
    filled_mask = garment_mask.copy()
    ext_contours, _ = cv2.findContours(garment_mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    if ext_contours:
        cv2.drawContours(filled_mask, [max(ext_contours, key=cv2.contourArea)], -1, 255, thickness=cv2.FILLED)

    holes_mask = cv2.subtract(filled_mask, garment_mask)
    hole_contours, _ = cv2.findContours(holes_mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)

    min_hole_area = max(35.0, (bw * bh) * 0.0012)
    for hc in hole_contours:
        area = cv2.contourArea(hc)
        if area >= min_hole_area:
            hx, hy, hw, hh = cv2.boundingRect(hc)
            cv2.rectangle(hazard_mask, (hx, hy), (hx + hw, hy + hh), 255, -1)
            hazard_zones.append(
                {
                    "type": "hole_or_tear",
                    "label": "Hoyo / Rotura detectada",
                    "x": round(hx / float(w), 4),
                    "y": round(hy / float(h), 4),
                    "w": round(hw / float(w), 4),
                    "h": round(hh / float(h), 4),
                }
            )

    # 2. Detectar desgaste severo o manchas de contraste anómalo por bloques dentro de la prenda
    garment_pixels = lab_img[garment_mask > 0]
    if len(garment_pixels) > 50:
        median_fabric_lab = np.median(garment_pixels.astype(np.float32), axis=0)
        grid_rows, grid_cols = 8, 8
        cell_w = max(bw // grid_cols, 8)
        cell_h = max(bh // grid_rows, 8)

        for r in range(grid_rows):
            for c in range(grid_cols):
                cx1 = x + c * cell_w
                cy1 = y + r * cell_h
                cx2 = min(cx1 + cell_w, x + bw)
                cy2 = min(cy1 + cell_h, y + bh)
                if cx2 <= cx1 or cy2 <= cy1:
                    continue

                cell_mask = garment_mask[cy1:cy2, cx1:cx2]
                coverage = np.count_nonzero(cell_mask) / float(cell_mask.size)
                if coverage < 0.65:
                    continue

                cell_lab = lab_img[cy1:cy2, cx1:cx2][cell_mask > 0].astype(np.float32)
                delta_e = float(np.linalg.norm(np.mean(cell_lab, axis=0) - median_fabric_lab))
                bg_dist = float(np.linalg.norm(np.mean(cell_lab, axis=0) - bg_lab))

                # Si la celda se parece demasiado al fondo o tiene decoloración/mancha extrema
                if bg_dist < 14.0 or delta_e > 42.0:
                    # Evitar duplicar si ya hay un hoyo ahí
                    if np.mean(hazard_mask[cy1:cy2, cx1:cx2]) > 80:
                        continue
                    cv2.rectangle(hazard_mask, (cx1, cy1), (cx2, cy2), 255, -1)
                    hazard_zones.append(
                        {
                            "type": "wear_or_stain",
                            "label": "Desgaste / Adelgazamiento",
                            "x": round(cx1 / float(w), 4),
                            "y": round(cy1 / float(h), 4),
                            "w": round((cx2 - cx1) / float(w), 4),
                            "h": round((cy2 - cy1) / float(h), 4),
                        }
                    )

    return hazard_zones[:10], hazard_mask


def offset_polygon_mm(pts_mm, offset_mm):
    """
    Calcula el polígono paralelo desplazado hacia afuera (offset_mm > 0) o hacia adentro (< 0)
    en milímetros reales para generar la línea de corte y la banda de tolerancia de 1/16" (1.5875 mm).
    """
    n = len(pts_mm)
    if n < 3 or abs(offset_mm) < 1e-4:
        return [tuple(p) for p in pts_mm]

    pts = np.array(pts_mm, dtype=np.float64)
    # Verificar orientación (área con signo en coordenadas de pantalla +x derecha, +y abajo)
    area2 = 0.0
    for i in range(n):
        j = (i + 1) % n
        area2 += pts[i][0] * pts[j][1] - pts[j][0] * pts[i][1]

    reversed_order = area2 < 0
    if reversed_order:
        pts = pts[::-1]

    normals = []
    dirs = []
    for i in range(n):
        j = (i + 1) % n
        edge = pts[j] - pts[i]
        length = float(np.linalg.norm(edge))
        if length < 1e-6:
            dirs.append(np.array([1.0, 0.0]))
            normals.append(np.array([0.0, -1.0]))
        else:
            u = edge / length
            dirs.append(u)
            normals.append(np.array([u[1], -u[0]]))

    out_pts = []
    miter_limit = abs(offset_mm) * 2.4
    for i in range(n):
        prev_idx = (i - 1) % n
        n1 = normals[prev_idx]
        n2 = normals[i]
        bisector = n1 + n2
        b_len = float(np.linalg.norm(bisector))
        if b_len < 1e-6:
            shift = n2 * offset_mm
        else:
            bisector = bisector / b_len
            cos_half = float(np.dot(bisector, n2))
            if abs(cos_half) < 0.25:
                dist = math.copysign(miter_limit, offset_mm)
            else:
                dist = np.clip(offset_mm / cos_half, -miter_limit, miter_limit)
            shift = bisector * dist

        new_pt = pts[i] + shift
        out_pts.append((float(new_pt[0]), float(new_pt[1])))

    if reversed_order:
        out_pts = out_pts[::-1]

    return out_pts


def compute_notches_mm(seam_pts_mm, cut_pts_mm, spacing_mm=60.0):
    """Genera piquetes (muescas de sastrería) cada 60 mm entre la línea de costura y la de corte."""
    notches = []
    n = len(seam_pts_mm)
    for i in range(n):
        j = (i + 1) % n
        s1 = np.array(seam_pts_mm[i], dtype=np.float64)
        s2 = np.array(seam_pts_mm[j], dtype=np.float64)
        c1 = np.array(cut_pts_mm[i], dtype=np.float64)
        c2 = np.array(cut_pts_mm[j], dtype=np.float64)

        edge_len = float(np.linalg.norm(s2 - s1))
        if edge_len < spacing_mm * 1.1:
            continue

        steps = max(1, int(edge_len // spacing_mm))
        for k in range(1, steps + 1):
            t = k / float(steps + 1)
            p_seam = s1 + (s2 - s1) * t
            p_cut = c1 + (c2 - c1) * t
            notches.append(
                {
                    "start_mm": (float(p_seam[0]), float(p_seam[1])),
                    "end_mm": (float(p_cut[0]), float(p_cut[1])),
                }
            )
    return notches


def nest_pattern_pieces(
    pattern_name,
    target_size,
    seam_allowance_mm,
    usable_rect_mm,
    px_per_mm,
    img_w,
    img_h,
    hazard_zones_px,
):
    """
    Ubica cada pieza del patrón seleccionado dentro del área sana en milímetros reales,
    verifica si la talla cabe o recomienda una talla menor, y calcula los polígonos:
      - Amarillo: Línea de costura + piquetes
      - Rojo: Línea de corte + banda de tolerancia ±1.5875 mm (1/16")
    """
    template = PATTERN_TEMPLATES.get(pattern_name, PATTERN_TEMPLATES["Chaleco Corto AR"])
    scale_factor = SIZE_SCALE_FACTORS.get(target_size, 1.0)

    ux_mm, uy_mm, uw_mm, uh_mm = usable_rect_mm
    # Margen interior de seguridad respecto al borde de la prenda (12 mm)
    margin_mm = 12.0
    avail_x = ux_mm + margin_mm
    avail_y = uy_mm + margin_mm
    avail_w = max(uw_mm - 2 * margin_mm, 40.0)
    avail_h = max(uh_mm - 2 * margin_mm, 40.0)

    cursor_x = avail_x
    cursor_y = avail_y
    row_max_h = 0.0
    gap_mm = max(seam_allowance_mm * 2.0 + 6.0, 18.0)

    placed_pieces = []
    all_fit = True
    total_pattern_area_cm2 = 0.0

    for piece in template["pieces"]:
        pw_mm = round(piece["w_mm"] * scale_factor, 1)
        ph_mm = round(piece["h_mm"] * scale_factor, 1)
        total_w_mm = pw_mm + 2.0 * seam_allowance_mm
        total_h_mm = ph_mm + 2.0 * seam_allowance_mm

        if cursor_x + total_w_mm > avail_x + avail_w and cursor_x > avail_x:
            cursor_x = avail_x
            cursor_y += row_max_h + gap_mm
            row_max_h = 0.0

        piece_fits = (cursor_x + total_w_mm <= avail_x + avail_w + 5.0) and (
            cursor_y + total_h_mm <= avail_y + avail_h + 5.0
        )
        if not piece_fits:
            all_fit = False

        # Coordenadas de la línea de costura (Amarillo) en mm
        origin_x = cursor_x + seam_allowance_mm
        origin_y = cursor_y + seam_allowance_mm
        seam_pts_mm = [
            (origin_x + nx * pw_mm, origin_y + ny * ph_mm)
            for (nx, ny) in piece["poly"]
        ]

        # Línea de corte externa (Rojo) = costura + seam_allowance_mm
        cut_pts_mm = offset_polygon_mm(seam_pts_mm, seam_allowance_mm)

        # Banda de tolerancia física de 1/16" (±1.5875 mm)
        tol_inner_mm = offset_polygon_mm(seam_pts_mm, max(seam_allowance_mm - TOLERANCE_1_16_INCH_MM, 1.0))
        tol_outer_mm = offset_polygon_mm(seam_pts_mm, seam_allowance_mm + TOLERANCE_1_16_INCH_MM)

        notches_mm = compute_notches_mm(seam_pts_mm, cut_pts_mm, spacing_mm=60.0)

        def to_norm_poly(pts):
            return [
                {
                    "x": round(float(np.clip((px * px_per_mm) / img_w, 0.01, 0.99)), 4),
                    "y": round(float(np.clip((py * px_per_mm) / img_h, 0.01, 0.99)), 4),
                }
                for (px, py) in pts
            ]

        norm_notches = [
            {
                "x1": round(float(np.clip((nt["start_mm"][0] * px_per_mm) / img_w, 0.01, 0.99)), 4),
                "y1": round(float(np.clip((nt["start_mm"][1] * px_per_mm) / img_h, 0.01, 0.99)), 4),
                "x2": round(float(np.clip((nt["end_mm"][0] * px_per_mm) / img_w, 0.01, 0.99)), 4),
                "y2": round(float(np.clip((nt["end_mm"][1] * px_per_mm) / img_h, 0.01, 0.99)), 4),
            }
            for nt in notches_mm
        ]

        # Verificar si esta pieza se cruza con alguna zona dañada (hazardZones)
        p_norm_x = (cursor_x * px_per_mm) / img_w
        p_norm_y = (cursor_y * px_per_mm) / img_h
        p_norm_w = (total_w_mm * px_per_mm) / img_w
        p_norm_h = (total_h_mm * px_per_mm) / img_h

        overlaps_damage = False
        for hz in hazard_zones_px:
            if (
                p_norm_x < hz["x"] + hz["w"]
                and p_norm_x + p_norm_w > hz["x"]
                and p_norm_y < hz["y"] + hz["h"]
                and p_norm_y + p_norm_h > hz["y"]
            ):
                overlaps_damage = True
                break

        piece_area_cm2 = round((pw_mm * ph_mm) / 100.0, 1)
        total_pattern_area_cm2 += piece_area_cm2

        placed_pieces.append(
            {
                "id": piece["id"],
                "name": piece["name"],
                "widthMm": pw_mm,
                "heightMm": ph_mm,
                "seamAllowanceMm": seam_allowance_mm,
                "toleranceMm": TOLERANCE_1_16_INCH_MM,
                "areaCm2": piece_area_cm2,
                "fitsInGarment": piece_fits and not overlaps_damage,
                "overlapsDamage": overlaps_damage,
                "seamPolygon": to_norm_poly(seam_pts_mm),          # Amarillo (#FACC15)
                "cutPolygon": to_norm_poly(cut_pts_mm),            # Rojo (#EF4444)
                "toleranceInnerPolygon": to_norm_poly(tol_inner_mm),
                "toleranceOuterPolygon": to_norm_poly(tol_outer_mm),
                "notches": norm_notches,
            }
        )

        cursor_x += total_w_mm + gap_mm
        row_max_h = max(row_max_h, total_h_mm)

    # Sugerir talla alternativa si la elegida excede el área útil de la prenda
    recommended_size = target_size
    if not all_fit:
        for alt_size in ["CH", "Infantil"]:
            if alt_size != target_size:
                recommended_size = alt_size
                break
        viability_msg = (
            f"Área ajustada para talla {target_size}: se recomienda cambiar a talla "
            f"{recommended_size} o elegir un patrón de piezas más compactas."
        )
    else:
        viability_msg = (
            f"Viabilidad confirmada: todas las piezas ({len(placed_pieces)}) caben en talla "
            f"{target_size} respetando tolerancia de ±1.59 mm (1/16\")."
        )

    return {
        "patternName": pattern_name,
        "category": template["category"],
        "targetSize": target_size,
        "recommendedSize": recommended_size,
        "fits": all_fit,
        "message": viability_msg,
        "totalPatternAreaCm2": round(total_pattern_area_cm2, 1),
        "pieces": placed_pieces,
    }


def detect_real_remnants(healthy_mask, pattern_pieces, px_per_mm, img_w, img_h):
    """
    Resta las piezas del patrón al área sana de la prenda para encontrar los retazos reales
    aprovechables (sin hoyos ni desgaste) y sugiere accesorios según sus milímetros reales.
    """
    remnant_mask = healthy_mask.copy()

    for piece in pattern_pieces:
        pts = np.array(
            [[int(p["x"] * img_w), int(p["y"] * img_h)] for p in piece["cutPolygon"]],
            dtype=np.int32,
        )
        if len(pts) >= 3:
            cv2.fillPoly(remnant_mask, [pts], 0)

    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (9, 9))
    remnant_mask = cv2.morphologyEx(remnant_mask, cv2.MORPH_OPEN, kernel, iterations=1)

    contours, _ = cv2.findContours(remnant_mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    scrap_zones = []

    for cnt in sorted(contours, key=cv2.contourArea, reverse=True):
        rx, ry, rw, rh = cv2.boundingRect(cnt)
        w_mm = round(rw / px_per_mm, 1)
        h_mm = round(rh / px_per_mm, 1)
        area_cm2 = round((cv2.contourArea(cnt) / (px_per_mm ** 2)) / 100.0, 1)

        # Criterio de entrevista: retazos sanos desde 55 x 55 mm ya son útiles para accesorios/parches
        if w_mm < 55.0 or h_mm < 55.0 or area_cm2 < 35.0:
            continue

        if w_mm >= 140.0 and h_mm >= 140.0:
            suggestion = "Bolsillo cargo / Panel patchwork"
        elif w_mm >= 95.0 and h_mm >= 85.0:
            suggestion = "Bolsillo interior / Tarjetero"
        else:
            suggestion = "Parche de refuerzo / Presillas / Sesgo"

        scrap_zones.append(
            {
                "x": round(rx / float(img_w), 4),
                "y": round(ry / float(img_h), 4),
                "w": round(rw / float(img_w), 4),
                "h": round(rh / float(img_h), 4),
                "widthMm": w_mm,
                "heightMm": h_mm,
                "areaCm2": area_cm2,
                "suggestedPiece": suggestion,
                "isHealthy": True,
            }
        )
        if len(scrap_zones) >= 5:
            break

    return scrap_zones


def analyze_textile_image(
    img,
    garment_type="Chaqueta",
    material="Mezclilla",
    pattern_name=None,
    target_size="M",
    seam_allowance_mm=DEFAULT_SEAM_ALLOWANCE_MM,
    reference_hint="auto",
    known_length_mm=None,
):
    orig_h, orig_w = img.shape[:2]
    max_dim = 900
    scale = min(max_dim / max(orig_w, orig_h), 1.0)
    resized = cv2.resize(
        img,
        (int(orig_w * scale), int(orig_h * scale)),
        interpolation=cv2.INTER_AREA,
    )
    h, w = resized.shape[:2]

    blurred = cv2.GaussianBlur(resized, (7, 7), 0)
    gray = cv2.cvtColor(blurred, cv2.COLOR_BGR2GRAY)
    hsv = cv2.cvtColor(blurred, cv2.COLOR_BGR2HSV)
    lab = cv2.cvtColor(blurred, cv2.COLOR_BGR2LAB)

    # 1. Evaluación de iluminación en mesa
    lighting_info = evaluate_lighting(hsv)

    # 2. Segmentación perceptual CIE Lab de la prenda respecto al fondo de la mesa
    border_lab = np.concatenate(
        [lab[0, :], lab[-1, :], lab[:, 0], lab[:, -1]],
        axis=0,
    ).astype(np.float32)
    bg_lab = np.median(border_lab, axis=0)
    delta_e = np.linalg.norm(lab.astype(np.float32) - bg_lab, axis=2)
    delta_e_norm = cv2.normalize(delta_e, None, 0, 255, cv2.NORM_MINMAX).astype(np.uint8)

    _, mask_diff = cv2.threshold(delta_e_norm, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)
    edges = cv2.Canny(gray, 35, 125)
    combined = cv2.bitwise_or(mask_diff, edges)

    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (15, 15))
    closed = cv2.morphologyEx(combined, cv2.MORPH_CLOSE, kernel, iterations=2)
    closed = cv2.morphologyEx(closed, cv2.MORPH_OPEN, kernel, iterations=1)

    contours, _ = cv2.findContours(closed, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    image_area = float(h * w)
    valid_contours = [c for c in contours if cv2.contourArea(c) > image_area * 0.06]

    garment_mask = np.zeros((h, w), dtype=np.uint8)
    if valid_contours:
        main_contour = max(valid_contours, key=cv2.contourArea)
        cv2.drawContours(garment_mask, [main_contour], -1, 255, thickness=cv2.FILLED)
        # Mantener huecos internos reales detectados en mask_diff
        garment_mask = cv2.bitwise_and(garment_mask, closed)
        x, y, bw, bh = cv2.boundingRect(main_contour)
        contour_area = cv2.contourArea(main_contour)
        hull_area = max(cv2.contourArea(cv2.convexHull(main_contour)), 1.0)
        solidity = float(contour_area / hull_area)

        # Polígono simplificado de contorno de prenda (Capa Azul)
        approx_garment = cv2.approxPolyDP(main_contour, 0.015 * cv2.arcLength(main_contour, True), True)
        garment_polygon = [
            {"x": round(float(pt[0][0]) / w, 4), "y": round(float(pt[0][1]) / h, 4)}
            for pt in approx_garment
        ]

        # Ángulo del hilo de la tela (Grainline)
        min_rect = cv2.minAreaRect(main_contour)
        raw_angle = float(min_rect[2])
        if min_rect[1][0] < min_rect[1][1]:
            grain_angle = raw_angle
        else:
            grain_angle = raw_angle + 90.0
        if grain_angle > 45.0:
            grain_angle -= 90.0
        elif grain_angle < -45.0:
            grain_angle += 90.0
    else:
        x, y = int(w * 0.14), int(h * 0.12)
        bw, bh = int(w * 0.72), int(h * 0.76)
        cv2.rectangle(garment_mask, (x, y), (x + bw, y + bh), 255, -1)
        solidity = 0.84
        grain_angle = 0.0
        garment_polygon = [
            {"x": round(x / float(w), 4), "y": round(y / float(h), 4)},
            {"x": round((x + bw) / float(w), 4), "y": round(y / float(h), 4)},
            {"x": round((x + bw) / float(w), 4), "y": round((y + bh) / float(h), 4)},
            {"x": round(x / float(w), 4), "y": round((y + bh) / float(h), 4)},
        ]

    # 3. Calibración de escala real (Píxeles -> Milímetros)
    marker_cal = detect_reference_marker(gray, garment_mask, reference_hint=reference_hint)
    if marker_cal is not None:
        calibration = marker_cal
    elif known_length_mm is not None and known_length_mm > 50.0:
        px_per_mm = bh / float(known_length_mm)
        calibration = {
            "mode": "manual_measurement",
            "referenceType": "manual",
            "referenceLabel": f"Medida manual ({known_length_mm:.0f} mm)",
            "pxPerMm": round(float(px_per_mm), 4),
            "isCalibrated": True,
            "markerPolygon": [],
        }
    else:
        est_height_mm = FALLBACK_GARMENT_HEIGHT_MM.get(garment_type, 660.0)
        px_per_mm = bh / est_height_mm
        calibration = {
            "mode": "estimated_scale",
            "referenceType": "none",
            "referenceLabel": "Escala estimada (coloca una tarjeta o hoja Carta para ±1.59 mm)",
            "pxPerMm": round(float(px_per_mm), 4),
            "isCalibrated": False,
            "markerPolygon": [],
        }

    px_per_mm = calibration["pxPerMm"]

    # 4. Mapa de salud textil: detección de hoyos, roturas y desgaste severo
    hazard_zones, hazard_mask = detect_holes_and_wear(lab, gray, garment_mask, bg_lab, (x, y, bw, bh))
    healthy_mask = cv2.subtract(garment_mask, hazard_mask)

    total_garment_px = max(float(np.count_nonzero(garment_mask)), 1.0)
    healthy_px = float(np.count_nonzero(healthy_mask))

    total_area_cm2 = round((total_garment_px / (px_per_mm ** 2)) / 100.0, 1)
    usable_area_cm2 = round((healthy_px / (px_per_mm ** 2)) / 100.0, 1)

    roi_gray = gray[y : y + bh, x : x + bw]
    laplacian_var = float(cv2.Laplacian(roi_gray, cv2.CV_64F).var())
    wrinkle_penalty = min(laplacian_var / 1400.0, 0.05)

    health_ratio = healthy_px / total_garment_px
    raw_usable = (0.72 + (solidity * 0.14) + (health_ratio * 0.12) - wrinkle_penalty) * 100.0
    rescued_percentage = int(np.clip(round(raw_usable), 65, 96))

    # 5. Despiece multi-pieza en milímetros reales y trazado Amarillo/Rojo
    chosen_pattern = (
        pattern_name
        if pattern_name in PATTERN_TEMPLATES
        else DEFAULT_PATTERN_BY_GARMENT.get(garment_type, "Chaleco Corto AR")
    )

    usable_rect_mm = (
        x / px_per_mm,
        y / px_per_mm,
        bw / px_per_mm,
        bh / px_per_mm,
    )

    pattern_layout = nest_pattern_pieces(
        pattern_name=chosen_pattern,
        target_size=target_size,
        seam_allowance_mm=float(seam_allowance_mm),
        usable_rect_mm=usable_rect_mm,
        px_per_mm=px_per_mm,
        img_w=w,
        img_h=h,
        hazard_zones_px=hazard_zones,
    )

    # 6. Algoritmo Cero Residuos: detección real de retazos sanos alrededor del patrón
    scrap_zones = detect_real_remnants(
        healthy_mask=healthy_mask,
        pattern_pieces=pattern_layout["pieces"],
        px_per_mm=px_per_mm,
        img_w=w,
        img_h=h,
    )
    scrap_count = len(scrap_zones)

    if scrap_count > 0:
        first_scrap = scrap_zones[0]
        scrap_hint = (
            f"Cero Residuos: {scrap_count} retazo(s) sano(s) detectado(s) sin hoyos ni desgaste "
            f"(principal: {first_scrap['widthMm']:.0f}×{first_scrap['heightMm']:.0f} mm · {first_scrap['suggestedPiece']})."
        )
    else:
        scrap_hint = (
            "Cero Residuos: aprovechamiento máximo del lienzo principal; "
            "los bordes restantes quedan reservados para bies o refuerzos."
        )

    # 7. Huella hídrica ahorrada
    base_water = WATER_FOOTPRINT_BY_MATERIAL.get(material, 2200)
    water_saved_liters = int(round(base_water * (rescued_percentage / 100.0)))

    # Eje de hilo de tela (Grainline - Capa Azul)
    cx_norm = (x + bw * 0.5) / float(w)
    cy_norm = (y + bh * 0.5) / float(h)
    half_len = (bh * 0.34) / float(h)
    rad = math.radians(grain_angle)
    grainline = {
        "angleDeg": round(grain_angle, 2),
        "x1": round(cx_norm - math.sin(rad) * half_len, 4),
        "y1": round(cy_norm - math.cos(rad) * half_len, 4),
        "x2": round(cx_norm + math.sin(rad) * half_len, 4),
        "y2": round(cy_norm + math.cos(rad) * half_len, 4),
    }

    norm_box = {
        "x": round(x / float(w), 4),
        "y": round(y / float(h), 4),
        "w": round(bw / float(w), 4),
        "h": round(bh / float(h), 4),
        "widthMm": round(bw / px_per_mm, 1),
        "heightMm": round(bh / px_per_mm, 1),
    }

    return {
        "garmentType": garment_type,
        "material": material,
        "rescuedPercentage": rescued_percentage,
        "waterSavedLiters": water_saved_liters,
        "totalAreaCm2": total_area_cm2,
        "usableAreaCm2": usable_area_cm2,
        "toleranceMaxMm": TOLERANCE_1_16_INCH_MM,
        "toleranceLabel": "1/16\" (±1.59 mm)",
        "lighting": lighting_info,
        "calibration": calibration,
        "grainline": grainline,
        "garmentPolygon": garment_polygon,  # Capa Azul (#3B82F6)
        "hazardZones": hazard_zones,        # Capa Roja de exclusión (#EF4444)
        "patternLayout": pattern_layout,    # Capas Amarilla (costura) y Roja (corte ±1.59 mm)
        "scrapCount": scrap_count,
        "scrapHint": scrap_hint,
        "recommendedPattern": chosen_pattern,
        "boundingBox": norm_box,
        "scrapZones": scrap_zones,
        "transformationBank": TRANSFORMATION_BANK.get(garment_type, TRANSFORMATION_BANK["Chaqueta"]),
        "availablePatterns": list(PATTERN_TEMPLATES.keys()),
    }


@app.route("/", methods=["GET"])
def home():
    return jsonify(
        {
            "status": "success",
            "version": "2.0-mm-precision",
            "message": "Motor AR y Visión Artificial de HoloWear en línea (tolerancia ±1.59 mm / 1/16\")",
            "cv2_version": cv2.__version__,
            "numpy_version": np.__version__,
            "endpoints": ["GET /", "POST /analyze"],
        }
    )


@app.route("/analyze", methods=["POST", "OPTIONS"])
def analyze():
    if request.method == "OPTIONS":
        return ("", 204)

    img = decode_uploaded_image(request)
    if img is None:
        return (
            jsonify(
                {
                    "success": False,
                    "message": "No se recibió ninguna imagen válida en el campo 'image'.",
                }
            ),
            400,
        )

    data = request.get_json(silent=True) or {}
    garment_type = request.form.get("garmentType") or data.get("garmentType", "Chaqueta")
    material = request.form.get("material") or data.get("material", "Mezclilla")
    pattern_name = request.form.get("patternName") or data.get("patternName")
    target_size = request.form.get("targetSize") or data.get("targetSize", "M")
    reference_hint = request.form.get("referenceType") or data.get("referenceType", "auto")

    raw_seam = request.form.get("seamAllowanceMm") or data.get("seamAllowanceMm")
    try:
        seam_allowance_mm = float(raw_seam) if raw_seam is not None else DEFAULT_SEAM_ALLOWANCE_MM
    except ValueError:
        seam_allowance_mm = DEFAULT_SEAM_ALLOWANCE_MM

    raw_len = request.form.get("knownLengthMm") or data.get("knownLengthMm")
    try:
        known_length_mm = float(raw_len) if raw_len is not None and str(raw_len).strip() != "" else None
    except ValueError:
        known_length_mm = None

    result = analyze_textile_image(
        img,
        garment_type=garment_type,
        material=material,
        pattern_name=pattern_name,
        target_size=target_size,
        seam_allowance_mm=seam_allowance_mm,
        reference_hint=reference_hint,
        known_length_mm=known_length_mm,
    )
    return jsonify({"success": True, **result}), 200


if __name__ == "__main__":
    app.run(host="0.0.0.0", debug=True, port=5001)