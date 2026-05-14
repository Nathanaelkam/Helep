# 🔧 Code Completions Plan - Part B

## Overview

This document provides a detailed implementation plan for completing the two required code tasks:
1. **Circuit Breaker Pattern** - Complete the state machine
2. **3rd Matcher Strategy** - Add Round-Robin matcher

---

## 📋 Task 1: Complete Circuit Breaker Pattern

### **Current State Analysis**

**File Location**: `services/*/app/events.py` (same file in all 5 services)

**Current Implementation** (INCOMPLETE):
```python
class CircuitBreaker:
    def __init__(self, fail_threshold: int = 5, reset_after_s: float = 10.0):
        self.fail_threshold = fail_threshold
        self.reset_after_s = reset_after_s
        self.fails = 0
        self.opened_at: float | None = None

    def allow(self) -> bool:
        # TODO (student): implement open/half-open/closed state machine
        return True  # ❌ ALWAYS RETURNS TRUE - NOT WORKING!

    def record_success(self) -> None:
        self.fails = 0

    def record_failure(self) -> None:
        self.fails += 1
```

**Problem**: The `allow()` method always returns `True`, so the circuit breaker never actually "breaks" the circuit!

---

### **Circuit Breaker State Machine**

```
┌─────────────────────────────────────────────────────────────┐
│                    CIRCUIT BREAKER STATES                    │
└─────────────────────────────────────────────────────────────┘

    ┌──────────┐
    │  CLOSED  │  ← Normal operation
    │ (Working)│     Requests allowed
    └────┬─────┘     Count failures
         │
         │ fails >= threshold
         ▼
    ┌──────────┐
    │   OPEN   │  ← Circuit broken
    │ (Broken) │     All requests blocked
    └────┬─────┘     Wait for timeout
         │
         │ timeout elapsed
         ▼
    ┌──────────┐
    │HALF_OPEN │  ← Testing recovery
    │ (Testing)│     Allow test request
    └────┬─────┘
         │
         ├─ Success → Back to CLOSED
         └─ Failure → Back to OPEN
```

---

### **Implementation Plan**

#### **Step 1: Add time import**
```python
import time  # Add at top of file
```

#### **Step 2: Implement the allow() method**

```python
def allow(self) -> bool:
    """
    Determine if a request should be allowed based on circuit state.
    
    States:
    - CLOSED: fails < threshold → allow requests
    - OPEN: fails >= threshold → block requests for reset_after_s
    - HALF_OPEN: after timeout → allow test request
    
    Returns:
        True if request is allowed, False otherwise
    """
    # STATE 1: CLOSED (Normal operation)
    if self.fails < self.fail_threshold:
        return True  # Circuit is closed, allow request
    
    # STATE 2: OPEN (Circuit broken)
    if self.opened_at is None:
        # First time hitting threshold, open the circuit
        self.opened_at = time.time()
        return False  # Block request
    
    # Check if enough time has passed to try again
    elapsed = time.time() - self.opened_at
    
    # STATE 3: HALF_OPEN (Testing if service recovered)
    if elapsed >= self.reset_after_s:
        # Reset and allow a test request
        self.fails = 0
        self.opened_at = None
        return True  # Allow test request
    
    # Still in OPEN state, keep blocking
    return False
```

#### **Step 3: Update record_success() to handle HALF_OPEN**

```python
def record_success(self) -> None:
    """Record a successful request. Resets failure counter."""
    self.fails = 0
    self.opened_at = None  # Close the circuit if it was open
```

---

### **How It Works - Example Scenario**

```
Time  | Fails | State      | allow() | Action
------|-------|------------|---------|---------------------------
0s    | 0     | CLOSED     | True    | Request 1 succeeds
1s    | 0     | CLOSED     | True    | Request 2 succeeds
2s    | 1     | CLOSED     | True    | Request 3 fails (Kafka down)
3s    | 2     | CLOSED     | True    | Request 4 fails
4s    | 3     | CLOSED     | True    | Request 5 fails
5s    | 4     | CLOSED     | True    | Request 6 fails
6s    | 5     | OPEN       | False   | Request 7 blocked (threshold hit)
7s    | 5     | OPEN       | False   | Request 8 blocked
8s    | 5     | OPEN       | False   | Request 9 blocked
...   | ...   | ...        | ...     | ...
16s   | 5     | OPEN       | False   | Still blocking (10s not elapsed)
17s   | 0     | HALF_OPEN  | True    | Test request allowed (10s elapsed)
18s   | 0     | CLOSED     | True    | Test succeeded, back to normal
```

---

### **Configuration Parameters**

| Parameter | Default | Meaning |
|-----------|---------|---------|
| `fail_threshold` | 5 | Number of failures before opening circuit |
| `reset_after_s` | 10.0 | Seconds to wait before testing recovery |

---

### **Testing the Circuit Breaker**

```python
# Test script (optional)
import time

breaker = CircuitBreaker(fail_threshold=3, reset_after_s=5)

# Simulate failures
for i in range(5):
    allowed = breaker.allow()
    print(f"Request {i+1}: {'Allowed' if allowed else 'Blocked'}")
    if allowed:
        breaker.record_failure()  # Simulate failure
    time.sleep(1)

# Wait for reset
print("Waiting 5 seconds for circuit to reset...")
time.sleep(5)

# Test recovery
allowed = breaker.allow()
print(f"Test request: {'Allowed' if allowed else 'Blocked'}")
if allowed:
    breaker.record_success()  # Simulate success
    print("Circuit recovered!")
```

---

### **Files to Update**

All 5 services have the same `events.py` file:

- [ ] `services/user-service/app/events.py`
- [ ] `services/sos-service/app/events.py`
- [ ] `services/dispatch-service/app/events.py`
- [ ] `services/notification-service/app/events.py`
- [ ] `services/analytics-service/app/events.py`

**Note**: The implementation is identical in all files!

---

## 📋 Task 2: Add 3rd Matcher Strategy (Round-Robin)

### **Current State Analysis**

**File Location**: `services/dispatch-service/app/matching.py`

**Current Strategies**:
1. ✅ `NearestMatcher` - Picks closest responder
2. ✅ `CredibilityWeightedMatcher` - Balances distance and trust
3. ❌ **MISSING** - Need to add a 3rd strategy

---

### **Strategy Comparison**

| Strategy | Algorithm | Use Case | Pros | Cons |
|----------|-----------|----------|------|------|
| **Nearest** | Haversine distance | Emergency response | Fast arrival | May overload nearby responders |
| **Credibility** | Trust score / distance | Quality matters | Balanced quality | More complex |
| **Round-Robin** | Rotate through list | Load balancing | Fair distribution | Ignores location |

---

### **Round-Robin Strategy Design**

#### **Concept**
Distribute incidents evenly across all available responders, regardless of location or credibility.

```
Responders: [R1, R2, R3]

Incident 1 → R1
Incident 2 → R2
Incident 3 → R3
Incident 4 → R1  (back to start)
Incident 5 → R2
Incident 6 → R3
...
```

#### **Benefits**
- ✅ Fair workload distribution
- ✅ Prevents responder burnout
- ✅ Simple and predictable
- ✅ No complex calculations

#### **Drawbacks**
- ❌ Ignores distance (may send far responder)
- ❌ Ignores credibility
- ❌ Not optimal for emergencies

---

### **Implementation Plan**

#### **Step 1: Create RoundRobinMatcher class**

```python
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
```

#### **Step 2: Update matcher() factory function**

```python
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
    
    # Default to nearest
    return NearestMatcher()
```

---

### **Alternative: Random Matcher**

If you prefer a different 3rd strategy, here's a **Random Matcher**:

```python
import random

class RandomMatcher:
    """
    Randomly select a responder from available pool.
    
    Provides unpredictable distribution, useful for testing
    or when no other criteria matter.
    """
    def pick(self, victim_lat: float, victim_lon: float, responders: Iterable) -> dict | None:
        responder_list = list(responders)
        
        if not responder_list:
            return None
        
        selected = random.choice(responder_list)
        
        return {
            "id": selected["id"],
            "selection_method": "random"
        }
```

---

### **Testing the Matcher**

```python
# Test script (optional)
from app.matching import RoundRobinMatcher

# Mock responders
responders = [
    {"id": "r1", "lat": 4.05, "lon": 9.77, "credibility": 0.9},
    {"id": "r2", "lat": 4.06, "lon": 9.78, "credibility": 0.8},
    {"id": "r3", "lat": 4.04, "lon": 9.76, "credibility": 0.7},
]

matcher = RoundRobinMatcher()

# Simulate 6 incidents
for i in range(6):
    result = matcher.pick(4.05, 9.77, responders)
    print(f"Incident {i+1}: Assigned to {result['id']} (rotation #{result['rotation_index']})")

# Expected output:
# Incident 1: Assigned to r1 (rotation #1)
# Incident 2: Assigned to r2 (rotation #2)
# Incident 3: Assigned to r3 (rotation #3)
# Incident 4: Assigned to r1 (rotation #4)
# Incident 5: Assigned to r2 (rotation #5)
# Incident 6: Assigned to r3 (rotation #6)
```

---

### **Configuration**

Set the matcher via environment variable:

```bash
# Use nearest (default)
export MATCHER=nearest

# Use credibility-weighted
export MATCHER=credibility

# Use round-robin
export MATCHER=roundrobin
```

In Kubernetes ConfigMap:
```yaml
env:
  - name: MATCHER
    value: "roundrobin"
```

---

### **Files to Update**

Only one file needs changes:

- [ ] `services/dispatch-service/app/matching.py`

---

## 📊 Implementation Summary

### **Task 1: Circuit Breaker**

| Aspect | Details |
|--------|---------|
| **Files** | 5 files (all `services/*/app/events.py`) |
| **Lines to change** | ~15 lines in `allow()` method |
| **Complexity** | Medium (state machine logic) |
| **Time estimate** | 30-45 minutes |
| **Testing** | Run docker-compose, trigger failures |

### **Task 2: Round-Robin Matcher**

| Aspect | Details |
|--------|---------|
| **Files** | 1 file (`services/dispatch-service/app/matching.py`) |
| **Lines to add** | ~25 lines (new class + factory update) |
| **Complexity** | Easy (simple rotation logic) |
| **Time estimate** | 15-20 minutes |
| **Testing** | Set `MATCHER=roundrobin`, trigger SOS |

---

## 🎯 Implementation Order

### **Recommended Approach**

1. **Start with Round-Robin Matcher** (easier, builds confidence)
   - Add `RoundRobinMatcher` class
   - Update `matcher()` function
   - Test with `MATCHER=roundrobin`

2. **Then Complete Circuit Breaker** (more complex)
   - Add `import time`
   - Implement `allow()` state machine
   - Update `record_success()`
   - Test by simulating Kafka failures

---

## ✅ Validation Checklist

### **Circuit Breaker**
- [ ] `import time` added to all 5 `events.py` files
- [ ] `allow()` method implements 3-state machine
- [ ] `record_success()` resets `opened_at`
- [ ] Test: Circuit opens after threshold failures
- [ ] Test: Circuit closes after timeout
- [ ] Test: Requests blocked when circuit open

### **Round-Robin Matcher**
- [ ] `RoundRobinMatcher` class added
- [ ] `matcher()` function updated
- [ ] Test: `MATCHER=roundrobin` works
- [ ] Test: Responders selected in rotation
- [ ] Test: Wraparound works (after last responder, back to first)

---

## 📝 Documentation Requirements

After implementation, you'll need to document these in `patterns-template.md`:

### **Part A.6: Circuit Breaker**
```markdown
### A.6 Circuit Breaker (stub → complete it)
- **Where:** `events.py` `class CircuitBreaker` (lines 57-75)
- **Task:** Completed the `allow()` state machine (CLOSED → OPEN → HALF_OPEN)
- **Lines added:** Lines 65-85 in `allow()` method
- **State transitions:**
  - CLOSED → OPEN: When `fails >= fail_threshold`
  - OPEN → HALF_OPEN: After `reset_after_s` seconds
  - HALF_OPEN → CLOSED: On successful test request
  - HALF_OPEN → OPEN: On failed test request
```

### **Part A.4: Strategy**
```markdown
### A.4 Strategy
- **Where:** `dispatch-service/app/matching.py`
- **How to switch:** environment variable `MATCHER`
- **Add a third strategy:** Added `RoundRobinMatcher` (lines 54-75)
  - Distributes load evenly across responders
  - Uses counter to rotate through available responders
  - Ignores location and credibility for fair distribution
```

---

## 🚀 Ready to Implement?

Once you review this plan and are ready, I can:

1. **Implement both tasks** (write all the code)
2. **Implement one at a time** (start with easier Round-Robin)
3. **Create test scripts** (to verify implementations work)
4. **Explain any part in more detail** (state machines, rotation logic, etc.)

What would you like to do next? 🤔
