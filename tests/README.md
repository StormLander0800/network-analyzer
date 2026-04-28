# Testes

Sugestão de validação manual:

```powershell
./src/NetworkAnalyzer.ps1 -InputFile ./examples/computadores.txt -Mode Professional -ExportJson
./src/NetworkAnalyzer.ps1 -InputFile ./examples/computadores.txt -Mode Simple
./src/NetworkAnalyzer.ps1 -InputFile ./examples/computadores.txt -Mode Flash
```

Para validação em CI, o workflow `.github/workflows/powershell-check.yml` faz checagem básica de sintaxe PowerShell.
