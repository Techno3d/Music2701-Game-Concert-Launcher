from pydantic import BaseModel

class Vote(BaseModel):
    session_num : int
    vote : str
    voter_id : str

class Ping(BaseModel):
    pass

class PingResponse(BaseModel):
    voting_status : bool
    all_options :  list[str] = None
    eliminated_options : list[int] = None