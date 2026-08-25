from pydantic import BaseModel, ConfigDict, EmailStr


class AccountDeletionRequestCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    email: EmailStr


class AccountDeletionRequestAccepted(BaseModel):
    message: str


class AccountDeletionResponse(BaseModel):
    message: str
