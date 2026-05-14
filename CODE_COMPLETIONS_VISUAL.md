# 🎨 Code Completions - Visual Guide

## Quick Visual Reference for Both Tasks

---

## 🔴 Task 1: Circuit Breaker State Machine

### **Visual State Diagram**

```
                    ┌─────────────────────────────────────┐
                    │     CIRCUIT BREAKER LIFECYCLE       │
                    └─────────────────────────────────────┘

                              ┌──────────┐
                              │  START   │
                              └────┬─────┘
                                   │
                                   ▼
                    ┌──────────────────────────────┐
                    │         CLOSED               │
                    │  (Normal Operation)          │
                    │                              │
                    │  • Requests: ✅ ALLOWED      │
                    │  • Action: Count failures    │
                    │  • Condition: fails < 5      │
                    └────────┬─────────────────────┘
                             │
                             │ ❌ fails >= 5
                             │
                             ▼
                    ┌──────────────────────────────┐
                    │          OPEN                │
                    │   (Circuit Broken)           │
                    │                              │
                    │  • Requests: ❌ BLOCKED      │
                    │  • Action: Wait timeout      │
                    │  • Duration: 10 seconds      │
                    └────────┬─────────────────────┘
                             │
                             │ ⏰ 10s elapsed
                             │
                             ▼
                    ┌──────────────────────────────┐
                    │       HALF_OPEN              │
                    │   (Testing Recovery)         │
                    │                              │
                    │  • Requests: ⚠️ ONE TEST     │
                    │  • Action: Try request       │
                    │  • Reset: fails = 0          │
                    └────────┬─────────────────────┘
                             │
                    ┌────────┴────────┐
                    │                 │
              ✅ Success         ❌ Failure
                    │                 │
                    ▼                 ▼
              Back to CLOSED    Back to OPEN
```

---

### **Code Flow Example**

```python
# Example: 7 requests with Kafka failures

Request 1: allow() → True  (fails=0, CLOSED)
           ✅ Success → record_success() → fails=0

Request 2: allow() → True  (fails=0, CLOSED)
           ❌ Failure → record_failure() → fails=1

Request 3: allow() → True  (fails=1, CLOSED)
           ❌ Failure → record_failure() → fails=2

Request 4: allow() → True  (fails=2, CLOSED)
           ❌ Failure → record_failure() → fails=3

Request 5: allow() → True  (fails=3, CLOSED)
           ❌ Failure → record_failure() → fails=4

Request 6: allow() → True  (fails=4, CLOSED)
           ❌ Failure → record_failure() → fails=5

Request 7: allow() → False (fails=5, OPEN) ← Circuit opens!
           🚫 BLOCKED (not even attempted)

... wait 10 seconds ...

Request 8: allow() → True  (fails=0, HALF_OPEN) ← Test request
           ✅ Success → record_success() → CLOSED
```

---

### **Implementation Pseudocode**

```python
def allow(self) -> bool:
    
    # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    # STATE 1: CLOSED (Normal operation)
    # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    if fails < threshold:
        return True  # ✅ Allow request
    
    # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    # STATE 2: OPEN (Circuit broken - first time)
    # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    if opened_at is None:
        opened_at = now()  # Record when we opened
        return False  # ❌ Block request
    
    # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    # Check if timeout elapsed
    # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    elapsed = now() - opened_at
    
    # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    # STATE 3: HALF_OPEN (Testing recovery)
    # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    if elapsed >= reset_timeout:
        fails = 0  # Reset counter
        opened_at = None  # Close circuit
        return True  # ⚠️ Allow test request
    
    # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    # Still in OPEN state
    # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    return False  # ❌ Keep blocking
```

---

## 🔵 Task 2: Round-Robin Matcher

### **Visual Rotation Diagram**

```
                    ┌─────────────────────────────────────┐
                    │      ROUND-ROBIN ROTATION           │
                    └─────────────────────────────────────┘

Available Responders: [R1, R2, R3]
Counter starts at: 0

┌─────────────┬─────────┬───────────┬──────────────┬─────────────┐
│  Incident   │ Counter │   Index   │   Selected   │   Counter   │
│             │ (before)│ (mod len) │   Responder  │   (after)   │
├─────────────┼─────────┼───────────┼──────────────┼─────────────┤
│ Incident 1  │    0    │  0 % 3=0  │      R1      │      1      │
│ Incident 2  │    1    │  1 % 3=1  │      R2      │      2      │
│ Incident 3  │    2    │  2 % 3=2  │      R3      │      3      │
│ Incident 4  │    3    │  3 % 3=0  │      R1      │      4      │ ← Wraparound
│ Incident 5  │    4    │  4 % 3=1  │      R2      │      5      │
│ Incident 6  │    5    │  5 % 3=2  │      R3      │      6      │
│ Incident 7  │    6    │  6 % 3=0  │      R1      │      7      │ ← Wraparound
└─────────────┴─────────┴───────────┴──────────────┴─────────────┘

Formula: index = counter % len(responders)
```

---

### **Comparison: All 3 Matchers**

```
Scenario: 3 responders, 1 victim

Victim Location: (4.05, 9.77)

Responders:
  R1: (4.051, 9.768) - distance: 1.2 km, credibility: 0.9
  R2: (4.061, 9.779) - distance: 1.5 km, credibility: 0.8
  R3: (4.041, 9.759) - distance: 2.1 km, credibility: 0.7


┌──────────────────────┬─────────────────────────────────────────┐
│      MATCHER         │            SELECTION LOGIC              │
├──────────────────────┼─────────────────────────────────────────┤
│                      │                                         │
│  NearestMatcher      │  Pick R1 (1.2 km - closest)            │
│                      │  ✅ Fast response                       │
│                      │  ❌ R1 may get overloaded               │
│                      │                                         │
├──────────────────────┼─────────────────────────────────────────┤
│                      │                                         │
│  CredibilityWeighted │  Calculate scores:                      │
│  Matcher             │    R1: 0.9 / (1.2+1) = 0.409           │
│                      │    R2: 0.8 / (1.5+1) = 0.320           │
│                      │    R3: 0.7 / (2.1+1) = 0.226           │
│                      │  Pick R1 (highest score)                │
│                      │  ✅ Balances quality & distance         │
│                      │                                         │
├──────────────────────┼─────────────────────────────────────────┤
│                      │                                         │
│  RoundRobinMatcher   │  If counter = 0: Pick R1               │
│                      │  If counter = 1: Pick R2               │
│                      │  If counter = 2: Pick R3               │
│                      │  If counter = 3: Pick R1 (wraparound)  │
│                      │  ✅ Fair distribution                   │
│                      │  ❌ Ignores location                    │
│                      │                                         │
└──────────────────────┴─────────────────────────────────────────┘
```

---

### **Implementation Pseudocode**

```python
class RoundRobinMatcher:
    def __init__(self):
        self.counter = 0  # Start at 0
    
    def pick(self, victim_lat, victim_lon, responders):
        
        # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
        # Step 1: Convert to list (for indexing)
        # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
        responder_list = list(responders)
        
        # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
        # Step 2: Handle empty list
        # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
        if not responder_list:
            return None  # No responders available
        
        # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
        # Step 3: Calculate index with wraparound
        # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
        index = self.counter % len(responder_list)
        
        # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
        # Step 4: Select responder at index
        # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
        selected = responder_list[index]
        
        # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
        # Step 5: Increment counter for next call
        # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
        self.counter += 1
        
        # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
        # Step 6: Return result
        # ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
        return {
            "id": selected["id"],
            "rotation_index": self.counter
        }
```

---

## 📊 Side-by-Side Comparison

### **Complexity**

```
┌─────────────────────┬──────────────┬──────────────┐
│       Aspect        │   Circuit    │  Round-Robin │
│                     │   Breaker    │   Matcher    │
├─────────────────────┼──────────────┼──────────────┤
│ Files to modify     │      5       │      1       │
│ Lines to add        │    ~15       │    ~25       │
│ Difficulty          │   Medium     │    Easy      │
│ Time estimate       │  30-45 min   │  15-20 min   │
│ Requires import     │  Yes (time)  │     No       │
│ State management    │  Yes (3)     │  Yes (1)     │
│ Testing complexity  │   Medium     │    Easy      │
└─────────────────────┴──────────────┴──────────────┘
```

---

## 🎯 Quick Implementation Checklist

### **Circuit Breaker** ⚡

```
□ Add: import time
□ Implement: allow() method with 3 states
□ Update: record_success() to reset opened_at
□ Test: Trigger 5+ failures
□ Test: Wait 10 seconds
□ Test: Verify circuit reopens
□ Copy: Same code to all 5 services
```

### **Round-Robin Matcher** 🎯

```
□ Add: RoundRobinMatcher class
□ Add: __init__ with counter = 0
□ Add: pick() method with rotation logic
□ Update: matcher() factory function
□ Test: Set MATCHER=roundrobin
□ Test: Trigger multiple SOS
□ Test: Verify rotation pattern
```

---

## 🚀 Ready to Code?

Both plans are now complete! You can:

1. ✅ **Implement Circuit Breaker first** (more complex, get it done)
2. ✅ **Implement Round-Robin first** (easier, build confidence)
3. ✅ **Implement both together** (I'll do all the code)
4. ❓ **Ask questions** (anything unclear?)

What would you like to do? 🤔
