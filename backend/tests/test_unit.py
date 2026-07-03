from backend.main import match_disease_from_text

def test_match_disease_from_text():
    assert match_disease_from_text("My palm has black weevil") == "Black Veevil"
    assert match_disease_from_text("caterpillar pest skeletonized") == "Caterpillar"
    assert match_disease_from_text("hello assistant") is None