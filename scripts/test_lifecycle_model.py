"""Exhaustive finite abstraction, not a proof of Firestore or JS execution."""
from collections import deque
from dataclasses import dataclass
import unittest


@dataclass(frozen=True)
class State:
    private: int = -1  # absent=-1; requested..received=0..4
    public: int = -1
    request_outcome: bool = False
    receipt_outcome: bool = False
    feedback_outcome: bool = False
    tombstone: bool = False


def transitions(s):
    yield s  # rollback, timeout before commit, identical replay
    if not s.request_outcome and not s.tombstone:
        yield State(0, 0, True)
    if s.private in (0, 1, 2):
        for target in range(s.private + 1, 4):
            yield State(target, target, True)
    if s.private == 3:
        yield State(4, 4, True, True)  # receipt
        yield State(4, 4, True)  # admin receipt
    if s.private == 4 and s.receipt_outcome and not s.feedback_outcome:
        yield State(4, 4, True, True, True)
    if s.private >= 0:
        yield State(tombstone=True)


class LifecycleModel(unittest.TestCase):
    def test_all_reachable_states(self):
        pending = deque([State()])
        seen = set()
        while pending:
            state = pending.popleft()
            if state in seen:
                continue
            seen.add(state)
            self.assertEqual(state.private, state.public)
            self.assertEqual(state.request_outcome, state.private >= 0)
            self.assertFalse(state.receipt_outcome and state.private != 4)
            self.assertFalse(state.feedback_outcome and not state.receipt_outcome)
            self.assertFalse(state.tombstone and state.request_outcome)
            for successor in transitions(state):
                if state.private >= 0 and successor.private >= 0:
                    self.assertGreaterEqual(successor.private, state.private)
                if state.tombstone:
                    self.assertEqual(successor, state)
                pending.append(successor)
        self.assertGreaterEqual(len(seen), 8)
