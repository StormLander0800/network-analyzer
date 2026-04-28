# Guia de Uso

## Preparar a lista de computadores

Crie um arquivo chamado `computadores.txt` ou use o exemplo disponível em `examples/computadores.txt`.

Cada linha deve conter um alvo:

```text
192.168.0.1
servidor01
notebook-diretoria
firewall.local
```

## Executar análise profissional

```powershell
./src/NetworkAnalyzer.ps1 -InputFile ./examples/computadores.txt -Mode Professional
```

## Executar análise rápida

```powershell
./src/NetworkAnalyzer.ps1 -InputFile ./examples/computadores.txt -Mode Flash
```

## Interpretar resultado

- `Online`: o alvo respondeu ao ICMP.
- `Offline`: o alvo não respondeu ao ICMP.
- `LatencyMs`: tempo médio de resposta em milissegundos.
- `Error`: mensagem técnica retornada pelo PowerShell quando houver falha.

## Atenção

Alguns firewalls bloqueiam ICMP. Portanto, um host pode aparecer como offline mesmo estando ligado e acessível por outros protocolos.
