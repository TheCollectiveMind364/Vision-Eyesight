"""Ed25519 helpers for local Hive node identity demonstrations.

Private keys are generated and held by the caller; this module never writes them.
"""
import base64
import hashlib
import json
from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey, Ed25519PublicKey


def generate_keypair():
    private_key = Ed25519PrivateKey.generate()
    private_bytes = private_key.private_bytes(
        encoding=serialization.Encoding.Raw,
        format=serialization.PrivateFormat.Raw,
        encryption_algorithm=serialization.NoEncryption(),
    )
    public_bytes = private_key.public_key().public_bytes(
        encoding=serialization.Encoding.Raw,
        format=serialization.PublicFormat.Raw,
    )
    return base64.b64encode(private_bytes).decode("ascii"), base64.b64encode(public_bytes).decode("ascii")


def fingerprint(public_key_b64: str) -> str:
    raw = base64.b64decode(public_key_b64, validate=True)
    if len(raw) != 32:
        raise ValueError("Ed25519 public keys must be 32 bytes")
    return hashlib.sha256(raw).hexdigest()


def canonical_message(envelope: dict) -> bytes:
    unsigned = {key: value for key, value in envelope.items() if key != "signature"}
    return json.dumps(unsigned, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode("utf-8")


def sign_envelope(envelope: dict, private_key_b64: str) -> dict:
    raw = base64.b64decode(private_key_b64, validate=True)
    if len(raw) != 32:
        raise ValueError("Ed25519 private keys must be 32 bytes")
    signed = dict(envelope)
    signed["signature"] = base64.b64encode(
        Ed25519PrivateKey.from_private_bytes(raw).sign(canonical_message(envelope))
    ).decode("ascii")
    return signed


def verify_envelope(envelope: dict, public_key_b64: str) -> bool:
    try:
        raw_key = base64.b64decode(public_key_b64, validate=True)
        signature = base64.b64decode(envelope["signature"], validate=True)
        if len(raw_key) != 32 or len(signature) != 64:
            return False
        Ed25519PublicKey.from_public_bytes(raw_key).verify(signature, canonical_message(envelope))
        return True
    except (KeyError, TypeError, ValueError, InvalidSignature):
        return False
