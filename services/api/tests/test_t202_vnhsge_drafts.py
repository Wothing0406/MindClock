import pytest

from app.services.vnhsge_english_drafts import DraftParseError, parse_english_draft


def _row(**changes):
    value = {'ID': 'fictional-01', 'Question': 'Choose a fruit.\nA. apple\nB. chair\nC. door\nD. window',
             'Choice': 'A', 'Explanation': 'Apple is a fruit.', 'Image_Question': '', 'Image_Answer': ''}
    return {**value, **changes}


def _parse(row):
    return parse_english_draft(row, source_file='synthetic/english.json', source_revision='synthetic-rev')


def test_parses_four_options_into_a_draft_without_approval():
    result = _parse(_row())
    assert result['stem'] == 'Choose a fruit.'
    assert result['options'] == ['apple', 'chair', 'door', 'window']
    assert result['correctIndex'] == 0
    assert result['status'] == 'draft' and result['reviewer'] is None
    assert result['rightsStatus'] == 'needs_review' and result['needsRubricReview']
    assert len(result['contentHash']) == 64


@pytest.mark.parametrize('changes', [
    {'Question': 'No options A. apple B. chair C. door'},
    {'Question': 'Choose A. apple B. chair C. door D. window A. extra'},
    {'Question': 'Choose A. apple B. APPLE C. door D. window'},
    {'Choice': 'E'},
    {'Image_Question': 'diagram.png'},
    {'Image_Answer': 'answer.png'},
    {'ID': ''},
])
def test_incomplete_or_ambiguous_rows_do_not_become_drafts(changes):
    with pytest.raises(DraftParseError):
        _parse(_row(**changes))


def test_source_revision_is_required_and_part_of_content_identity():
    with pytest.raises(DraftParseError):
        parse_english_draft(_row(), source_file='file.json', source_revision='')
    one = _parse(_row())
    two = parse_english_draft(_row(), source_file='synthetic/english.json', source_revision='rev-2')
    assert one['contentHash'] != two['contentHash']
