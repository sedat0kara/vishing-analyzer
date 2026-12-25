import json
import logging
import os
import re
from typing import Any, Dict, List, Optional, Tuple

from groq import AsyncGroq

from app.core.config import get_settings

logger = logging.getLogger("vishing.risk_engine")

# Regex kalıpları yalnızca hızlı bir ön tetikleyici (pre-trigger) ve
# Groq API erişilemediğinde fallback skoru hesaplamak için kullanılır.
RISK_PATTERNS: Dict[str, int] = {
    # Otorite Kullanımı
    r"\bpolis\b|\bemniyet\b": 15,
    r"\bsavc(ı|i)\b": 15,
    r"\bmahkeme\b": 15,
    r"\badliye\b": 15,

    # Hukuki / İcra Tehdidi
    r"\bicra\b": 25,
    r"\btutuklama\b": 30,
    r"\bgözalt(ı|i)\b": 30,
    r"\byasal işlem\b": 25,
    r"\bdava aç(ı|i)ld(ı|i)\b": 30,
    r"\bmahkeme karar(ı|i)\b": 30,
    r"\bdosya (masrafı|ücreti)\b": 35,
    r"\bsigorta borcu\b": 30,

    # Finansal Oltalama (Vishing)
    r"\bhesab(ı|i)n(ı|i)z (blok(e)?lendi|ask(ı|i)ya al(ı|i)nd(ı|i))\b": 40,
    r"\bkart(ı|i)n(ı|i)z iptal\b": 35,
    r"\bşüpheli işlem\b": 30,
    r"\byurt d(ı|i)ş(ı|i) transfer\b": 30,
    r"\bkredi kart(ı|i) (başvurus(u)?|borcu)\b": 25,
    r"\bhediye kazandınız\b": 35,
    r"\bçekiliş\b": 20,
    r"\bkargo iade\b": 25,
    r"\bpara transfer(i)?\b|\biban\b|\bhesaba yatır\b": 25,

    # Aciliyet / Panik
    r"\bhemen\b|\bacil\b|\bderhal\b": 20,
    r"\baksi halde\b|\byoksa\b": 25,
    r"\bson (uyarı|şans)\b": 25,

    # Bilgi Talebi (Kritik)
    r"\bkart bilg(ı|i)ler(ı|i)\b": 50,
    r"\bkimlik bilg(ı|i)ler(ı|i)\b": 50,
    r"\bsms doğrulama kodu\b|\bdoğrulama kodu\b": 60,
    r"\btek kullan(ı|i)ml(ı|i)k kod\b": 60,
    r"\bşifre\b|\bpin\b|\bcvv\b": 60,
    r"\bmobil onay\b": 40,

    # Sosyal Mühendislik
    r"\bgüvenlik birimi\b": 20,
    r"\bdoğrulama yapmam(ı|i)z gerekiyor\b": 25,
    r"\bteyit etmemiz gerekiyor\b": 20,
}

NEGATIONS: List[str] = [r"\bdeğil\b", r"\bdegil\b", r"\byalan\b", r"\bşaka\b"]

SYSTEM_PROMPT = """Sen telefon dolandırıcılığı (vishing) konusunda uzman kıdemli bir siber güvenlik analistisin.
Sana bir telefon görüşmesinin Türkçe metin dökümü (transkript) verilecek.
Görevin, konuşmanın bağlamını analiz ederek gerçek bir dolandırıcılık (otorite taklidi: polis/savcı/banka görevlisi, sahte icra/hukuk tehdidi, aciliyet/panik yaratma, şifre/kart/SMS onay kodu/para talebi) içerip içermediğini belirlemektir.

ÖNEMLİ KURALLAR:
1. Günlük sohbetler, film/dizi/haber anlatımları veya şakalaşmalar ("polis dizisi izledim", "şifremi unuttum") dolandırıcılık DEĞİLDİR; bunlara LOW ve düşük skor ver.
2. Gerçek dolandırıcılık göstergeleri (otorite baskısı + korku/aciliyet + para, IBAN, şifre veya onay kodu talebi) varsa MEDIUM veya HIGH ver.
3. Yanıtını SADECE geçerli bir JSON nesnesi olarak döndür:
{
  "risk_score": <0 ile 100 arası tam sayı>,
  "risk_level": "<LOW | MEDIUM | HIGH>",
  "reason": "<Bulgularını özetleyen 1 kısa ve net Türkçe cümle>"
}
"""


class HybridRiskEngine:
    """Regex ön tetikleyici + Groq LLM bağlamsal analiz hibrit risk motoru."""

    def __init__(
        self,
        api_key: Optional[str] = None,
        primary_model: Optional[str] = None,
        fallback_model: Optional[str] = None,
    ) -> None:
        settings = get_settings()
        resolved_key = api_key or settings.GROQ_API_KEY or os.getenv("GROQ_API_KEY")
        self.client: Optional[AsyncGroq] = (
            AsyncGroq(api_key=resolved_key) if resolved_key else None
        )
        self.primary_model = primary_model or settings.GROQ_PRIMARY_MODEL
        self.fallback_model = fallback_model or settings.GROQ_FALLBACK_MODEL

    @staticmethod
    def _regex_precheck(text: str) -> Tuple[int, List[str]]:
        """Metinde şüpheli vishing anahtar kalıplarını tarar."""
        lowered = text.lower()
        raw_score = 0
        matched_patterns: List[str] = []

        for pattern, weight in RISK_PATTERNS.items():
            matches = list(re.finditer(pattern, lowered))
            if matches:
                count = len(matches)
                raw_score += count * weight
                matched_patterns.append(f"{pattern} x{count}")

        return raw_score, matched_patterns

    @staticmethod
    def _score_to_level(score: int) -> str:
        if score >= 70:
            return "HIGH"
        if score >= 35:
            return "MEDIUM"
        return "LOW"

    def _regex_fallback(
        self,
        text: str,
        raw_score: int,
        matched_patterns: List[str],
        note: str = "",
    ) -> Dict[str, Any]:
        """LLM kullanılamadığında çalışan kural tabanlı güvenli fallback."""
        lowered = text.lower()
        adjusted_score = raw_score
        for neg in NEGATIONS:
            if re.search(neg, lowered):
                adjusted_score = int(adjusted_score * 0.7)

        normalized_score = max(0, min(adjusted_score, 100))
        if normalized_score >= 40:
            level = "HIGH"
        elif normalized_score >= 15:
            level = "MEDIUM"
        else:
            level = "LOW"

        reason = (
            f"{len(matched_patterns)} adet şüpheli dolandırıcılık kalıbı tespit edildi."
            if matched_patterns
            else "Şüpheli bir ifade tespit edilmedi."
        )
        if note:
            reason = f"{reason} ({note})"

        return {
            "risk_score": normalized_score,
            "risk_level": level,
            "reason": reason,
            "matched_patterns": matched_patterns,
            "engine": "regex_fallback",
        }

    async def _call_llm(
        self,
        text: str,
        model: str,
        matched_patterns: List[str],
    ) -> Dict[str, Any]:
        """Groq LLM üzerinden bağlamsal vishing analizi yapar."""
        if self.client is None:
            raise RuntimeError("Groq client is not initialized (missing GROQ_API_KEY).")

        user_prompt = (
            "Aşağıdaki telefon görüşmesi transkriptini analiz et:\n\n"
            f"Transkript: \"{text}\"\n"
            f"Ön tetikleyicide yakalanan kalıplar: {matched_patterns}\n\n"
            "Bu metin bir otorite taklidi, panik yaratma veya dolandırıcılık içeriyor mu? "
            "0-100 arası risk skoru, seviye ve 1 cümlelik sebep dön."
        )

        completion = await self.client.chat.completions.create(
            model=model,
            messages=[
                {"role": "system", "content": SYSTEM_PROMPT},
                {"role": "user", "content": user_prompt},
            ],
            temperature=0.0,
            max_tokens=256,
            response_format={"type": "json_object"},
        )

        content = completion.choices[0].message.content or "{}"
        parsed = json.loads(content)

        raw_score = parsed.get("risk_score", 0)
        try:
            score = max(0, min(int(raw_score), 100))
        except (TypeError, ValueError):
            score = 0

        raw_level = str(parsed.get("risk_level", "")).strip().upper()
        if raw_level not in {"LOW", "MEDIUM", "HIGH"}:
            raw_level = self._score_to_level(score)

        reason = str(parsed.get("reason", "")).strip() or "Bağlamsal risk analizi tamamlandı."

        return {
            "risk_score": score,
            "risk_level": raw_level,
            "reason": reason,
            "matched_patterns": matched_patterns,
            "engine": f"groq:{model}",
        }

    async def analyze_transcript(self, transcript: str) -> Dict[str, Any]:
        """Transkripti önce Regex ön tetikleyici, ardından gerekirse Groq LLM ile analiz eder."""
        clean_text = (transcript or "").strip()
        if not clean_text:
            return {
                "risk_score": 0,
                "risk_level": "LOW",
                "reason": "Analiz edilecek konuşma metni bulunmuyor.",
                "matched_patterns": [],
                "engine": "empty",
            }

        raw_score, matched_patterns = self._regex_precheck(clean_text)

        # Şüpheli kelime yoksa LLM çağrısı yapmadan hızlıca LOW dön
        if raw_score == 0:
            return {
                "risk_score": 0,
                "risk_level": "LOW",
                "reason": "Şüpheli bir ifade tespit edilmedi.",
                "matched_patterns": [],
                "engine": "regex_precheck",
            }

        if self.client is None:
            return self._regex_fallback(
                clean_text,
                raw_score,
                matched_patterns,
                note="API anahtarı bulunamadığı için kural motoru kullanıldı",
            )

        for model_name in (self.primary_model, self.fallback_model):
            try:
                return await self._call_llm(clean_text, model_name, matched_patterns)
            except Exception as exc:
                logger.warning("LLM risk analizi başarısız (%s): %s", model_name, exc)

        return self._regex_fallback(
            clean_text,
            raw_score,
            matched_patterns,
            note="LLM servisine ulaşılamadığı için kural motoru kullanıldı",
        )
