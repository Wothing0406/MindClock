from __future__ import annotations

from typing import Any
from fastapi.responses import JSONResponse


class AppError(Exception):
    """Lỗi nghiệp vụ chuẩn hóa trả đúng HTTP status & envelope `{ success: false, data: null, error: ... }`."""

    def __init__(self, status_code: int, code: str, message: str) -> None:
        super().__init__(message)
        self.status_code = status_code
        self.code = code
        self.message = message


def ok_envelope(data: Any, status_code: int = 200) -> JSONResponse:
    return JSONResponse(
        status_code=status_code,
        content={
            'success': True,
            'data': data,
            'error': None,
        },
    )


def err_envelope(status_code: int, code: str, message: str) -> JSONResponse:
    return JSONResponse(
        status_code=status_code,
        content={
            'success': False,
            'data': None,
            'error': {
                'code': code,
                'message': message,
            },
        },
    )
