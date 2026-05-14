"""Pattern: Strategy. Plug-in matching algorithms for choosing a responder.

Switch via env MATCHER=nearest|credibility|roundrobin.
"""
from __future__ import annotations
import math
import os
from typing import Iterable, Protocol


def haversine_m(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    R = 6_371_000.0
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp = math.radians(lat2 - lat1)
    dl = math.radians(lon2 - lon1)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * R * math.asin(math.sqrt(a))


class Responder(Protocol):
    id: str
    lat: float
    lon: float
    credibility: float


class Matcher(Protocol):
    def pick(self, victim_lat: float, victim_lon: float, responders: Iterable) -> dict | None: ...


class NearestMatcher:
    def pick(self, victim_lat, victim_lon, responders):
        best = None
        best_d = float("inf")
        for r in responders:
            d = haversine_m(victim_lat, victim_lon, r["lat"], r["lon"])
            if d < best_d:
                best, best_d = r, d
        return {"id": best["id"], "distance_m": best_d} if best else None


class CredibilityWeightedMatcher:
    """Score = credibility / (distance_km + 1). Higher score wins."""
    def pick(self, victim_lat, victim_lon, responders):
        best = None
        best_score = -1.0
        for r in responders:
            d_km = haversine_m(victim_lat, victim_lon, r["lat"], r["lon"]) / 1000.0
            score = r["credibility"] / (d_km + 1.0)
            if score > best_score:
                best, best_score = r, score
        if not best:
            return None
        return {"id": best["id"], "score": best_score}


class RoundRobinMatcher:
    """
    Distribute incidents evenly across all available responders.
    
    Uses a simple counter to rotate through responders in order.
    Ignores location and credibility for fair load distribution.
    """
    def __init__(self):
        self.counter = 0  # Track which responder to pick next
    
    def pick(self, victim_lat: float, victim_lon: float, responders: Iterable) -> dict | None:
        """
        Pick the next responder in rotation.
        
        Args:
            victim_lat: Victim's latitude (ignored in round-robin)
            victim_lon: Victim's longitude (ignored in round-robin)
            responders: List of available responders
        
        Returns:
            Dict with responder id and rotation index, or None if no responders
        """
        # Convert to list to allow indexing
        responder_list = list(responders)
        
        # No responders available
        if not responder_list:
            return None
        
        # Pick responder at current counter position (with wraparound)
        index = self.counter % len(responder_list)
        selected = responder_list[index]
        
        # Increment counter for next call
        self.counter += 1
        
        return {
            "id": selected["id"],
            "rotation_index": self.counter,
            "total_responders": len(responder_list)
        }


def matcher() -> Matcher:
    """
    Factory function to create the appropriate matcher based on env variable.
    
    Environment variable MATCHER can be:
    - "nearest" (default) - Pick closest responder
    - "credibility" - Balance distance and trust score
    - "roundrobin" - Rotate through responders evenly
    """
    name = os.getenv("MATCHER", "nearest").lower()
    if name == "credibility":
        return CredibilityWeightedMatcher()
    elif name == "roundrobin":
        return RoundRobinMatcher()
    return NearestMatcher()
