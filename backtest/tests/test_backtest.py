"""Statistics helpers (no network)."""
import pytest

from backtest import mcnemar_p


def outcomes(both, only_first, only_second, neither):
    """Predictions where the first/second model is right on that many trends."""
    first = ["spike"] * (both + only_first) + ["sustained"] * (only_second + neither)
    second = ["spike"] * both + ["sustained"] * only_first + ["spike"] * only_second + ["sustained"] * neither
    return ["spike"] * len(first), first, second


def test_mcnemar_uses_only_the_trends_the_models_disagree_on():
    # 4 vs 2: 2 * (1 + 6 + 15) / 64
    assert mcnemar_p(*outcomes(8, 4, 2, 2)) == pytest.approx(0.6875)
    assert mcnemar_p(*outcomes(80, 4, 2, 20)) == pytest.approx(0.6875)


def test_mcnemar_edge_cases():
    assert mcnemar_p(*outcomes(5, 0, 0, 5)) == 1.0       # never disagree
    assert mcnemar_p(*outcomes(5, 3, 3, 5)) == 1.0       # split evenly
    assert mcnemar_p(*outcomes(0, 10, 0, 0)) == pytest.approx(2 / 1024)
