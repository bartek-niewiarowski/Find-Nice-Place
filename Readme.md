# Find Nice Place
Aby uruchomić aplikację należy dodać klucz do Google Api w pliku config projektu Flutter oraz utwrzyć plik .env 
w projekcie mcp_server gdzie należy zapisać klucz do GROQ api.

Następnie:

1. Uruchomić mcp_server:
   python -m uvicorn api:app --host 0.0.0.0 --port 8000
2. Uruchomić aplikację flutter w Android Studio:
   - flutter pub get
   - flutter run
