from __future__ import annotations

from pathlib import Path

from fastapi import APIRouter, HTTPException
from fastapi.responses import FileResponse, RedirectResponse


_HERE = Path(__file__).resolve()
_WEB_DIR = _HERE.parent / 'web'


def _find_dir(*rel_parts_options: tuple[str, ...]) -> Path:
    bases: list[Path] = list(_HERE.parents)
    for base in bases:
        for rel in rel_parts_options:
            candidate = base.joinpath(*rel)
            if candidate.is_dir():
                return candidate
    return _WEB_DIR / rel_parts_options[0][-1]


_CAFE_ASSETS_DIR = _find_dir(
    ('app', 'assets', 'cafe_v2'),
    ('app_assets', 'cafe_v2'),
)
_CAFE_AUDIO_DIR = _find_dir(
    ('assets', 'cafe_v2', 'audio'),
    ('app_assets', 'cafe_audio'),
)
_WEB_ASSETS_DIR = _WEB_DIR / 'assets'


def _safe_child(base_dir: Path, rel_path: str) -> Path:
    clean = rel_path.strip().lstrip('/')
    if not clean or '..' in clean.split('/'):
        raise HTTPException(status_code=404, detail='Asset not found')
    base_resolved = base_dir.resolve()
    candidate = (base_resolved / clean).resolve()
    try:
        candidate.relative_to(base_resolved)
    except ValueError as exc:
        raise HTTPException(status_code=404, detail='Invalid asset path') from exc
    if not candidate.is_file():
        raise HTTPException(status_code=404, detail='Asset not found')
    return candidate


def create_web_portal_router() -> APIRouter:
    """Router cho Web Portal chuẩn Rockstar & Game Quán Cafe 2D trên trình duyệt PC."""
    router = APIRouter()

    @router.api_route('/', methods=['GET', 'HEAD'], include_in_schema=False)
    def web_portal_home() -> FileResponse:
        return FileResponse(
            _WEB_DIR / 'index.html',
            media_type='text/html; charset=utf-8',
            headers={'Cache-Control': 'no-store'},
        )

    @router.api_route('/play', methods=['GET', 'HEAD'], include_in_schema=False)
    def web_portal_play() -> RedirectResponse:
        return RedirectResponse(url='/#play-cafe', status_code=307)

    @router.api_route('/web/portal.css', methods=['GET', 'HEAD'], include_in_schema=False)
    def web_portal_css() -> FileResponse:
        return FileResponse(
            _WEB_DIR / 'portal.css',
            media_type='text/css; charset=utf-8',
            headers={'Cache-Control': 'no-store'},
        )

    @router.api_route('/web/portal.js', methods=['GET', 'HEAD'], include_in_schema=False)
    def web_portal_js() -> FileResponse:
        return FileResponse(
            _WEB_DIR / 'portal.js',
            media_type='application/javascript; charset=utf-8',
            headers={'Cache-Control': 'no-store'},
        )

    @router.api_route('/web/assets/{asset_path:path}', methods=['GET', 'HEAD'], include_in_schema=False)
    def serve_web_banner_asset(asset_path: str) -> FileResponse:
        file_path = _safe_child(_WEB_ASSETS_DIR, asset_path)
        return FileResponse(file_path, headers={'Cache-Control': 'public, max-age=3600'})

    @router.api_route('/cafe-assets/{asset_path:path}', methods=['GET', 'HEAD'], include_in_schema=False)
    def serve_cafe_asset(asset_path: str) -> FileResponse:
        file_path = _safe_child(_CAFE_ASSETS_DIR, asset_path)
        return FileResponse(file_path, headers={'Cache-Control': 'public, max-age=3600'})

    @router.api_route('/cafe-audio/{audio_path:path}', methods=['GET', 'HEAD'], include_in_schema=False)
    def serve_cafe_audio(audio_path: str) -> FileResponse:
        file_path = _safe_child(_CAFE_AUDIO_DIR, audio_path)
        return FileResponse(file_path, headers={'Cache-Control': 'public, max-age=3600'})

    return router
