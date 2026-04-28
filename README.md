# M.A.Dev Network Analyzer 🛰️

Ferramenta PowerShell profissional para análise rápida de disponibilidade de ativos de rede, ideal para times de TI, suporte, infraestrutura, NOC e inventário operacional.

A ferramenta lê uma lista de computadores, servidores, IPs ou dispositivos de rede e gera relatórios em CSV, TXT e opcionalmente JSON, usando o comando nativo `Test-Connection` do PowerShell.

```text
███╗   ███╗      █████╗      ██████╗   ███████╗ ██╗   ██╗
████╗ ████║     ██╔══██╗     ██╔══██╗  ██╔════╝ ██║   ██║
██╔████╔██║     ███████║     ██║  ██║  █████╗   ██║   ██║
██║╚██╔╝██║     ██╔══██║     ██║  ██║  ██╔══╝   ╚██╗ ██╔╝
██║ ╚═╝ ██║     ██║  ██║     ██████╔╝  ███████╗  ╚████╔╝
╚═╝     ╚═╝     ╚═╝  ╚═╝     ╚═════╝   ╚══════╝   ╚═══╝

                M . A . D E V   •   T O O L S
```

## Objetivo

O objetivo é substituir testes manuais de ping por uma rotina padronizada, rastreável e exportável. Em vez de abrir o terminal e testar computador por computador, basta manter uma lista de ativos e executar a análise.

## Recursos

- Leitura de alvos a partir de arquivo `.txt`.
- Suporte a hostnames, FQDNs e endereços IP.
- Três modos de execução: `Professional`, `Flash` e `Simple`.
- Exportação automática para CSV e TXT.
- Exportação opcional para JSON.
- Resumo executivo com total online, offline e percentual de disponibilidade.
- Tratamento de erro por host.
- Arquitetura simples, limpa e fácil de evoluir.
- Pronto para GitHub, documentação, versionamento e CI.

## Modos de uso

### 1. Professional

Modo recomendado para rotina operacional. Ele retorna um objeto estruturado com alvo, status, latência média, data da verificação, modo de execução e erro, caso exista.

```powershell
powershell -ExecutionPolicy Bypass -File NetworkAnalyzer.ps1 -InputFile computadores.txt
```

### 2. Flash

Modo voltado para maior volume de computadores. Usa `-AsJob` no `Test-Connection`, executando os testes de forma paralela por jobs do PowerShell.

```powershell
./src/NetworkAnalyzer.ps1 -InputFile ./examples/computadores.txt -Mode Flash
```

### 3. Simple

Modo direto e elegante, inspirado no script original. Ideal para quem quer apenas saber se o ativo respondeu ou não.

```powershell
./src/NetworkAnalyzer.ps1 -InputFile ./examples/computadores.txt -Mode Simple
```

## Gerar JSON

```powershell
./src/NetworkAnalyzer.ps1 -InputFile ./examples/computadores.txt -Mode Professional -ExportJson
```

## Acumular resultado no mesmo arquivo

```powershell
./src/NetworkAnalyzer.ps1 -InputFile ./examples/computadores.txt -Mode Professional -Append
```

## Parâmetros

| Parâmetro | Descrição | Padrão |
|---|---|---|
| `-InputFile` | Arquivo com a lista de computadores/IPs | `computadores.txt` |
| `-OutputDirectory` | Pasta onde os relatórios serão salvos | `reports` |
| `-Mode` | Modo de execução: Professional, Flash ou Simple | `Professional` |
| `-Count` | Quantidade de pacotes ICMP por alvo | `1` |
| `-ExportJson` | Exporta também em JSON | Desativado |
| `-Append` | Acrescenta resultado em arquivos fixos | Desativado |

## Exemplo de arquivo de entrada

```text
localhost
127.0.0.1
8.8.8.8
servidor-arquivos
firewall.local
```

Linhas iniciadas com `#` são ignoradas, permitindo comentários no arquivo.

## Explicação dos códigos originais

### Versão Professional

```powershell
Get-Content computadores.txt | ForEach-Object {
    $status = if (Test-Connection -ComputerName $_ -Count 1 -Quiet) { "Online" } else { "Offline" }
    [PSCustomObject]@{
        Computador = $_
        Status     = $status
        Data       = (Get-Date -Format "dd/MM/yyyy HH:mm:ss")
    }
} | Export-Csv -Path "resultado.csv" -NoTypeInformation -Append -Encoding UTF8
```

Esse script lê o arquivo `computadores.txt` linha por linha. Para cada linha, executa `Test-Connection` com apenas um pacote. O parâmetro `-Quiet` faz o comando retornar apenas verdadeiro ou falso. Depois disso, o script cria um objeto PowerShell organizado com computador, status e data. No final, exporta tudo para CSV.

A vantagem dessa abordagem é que o resultado fica estruturado e pode ser aberto no Excel, Power BI, LibreOffice, sistemas de inventário ou ferramentas de auditoria.

### Versão Flash

```powershell
$computadores = Get-Content computadores.txt
Test-Connection -ComputerName $computadores -Count 1 -AsJob | 
    Receive-Job -Wait -AutoRemoveJob | 
    Select-Object Address, Status | 
    Out-File "resultado.txt"
```

Esse script carrega todos os computadores de uma vez e usa `-AsJob`, que permite executar os testes em paralelo. Isso é útil quando existem dezenas ou centenas de ativos.

A vantagem é performance. A desvantagem é que, dependendo da versão do PowerShell e do ambiente, a saída pode variar um pouco e exigir tratamento adicional para relatório executivo.

### Versão Simple

```powershell
Get-Content computadores.txt | ForEach-Object {
    if (Test-Connection -ComputerName $_ -Count 1 -Quiet) {
        "$_ - Online"
    } else {
        "$_ - Offline"
    }
} | Add-Content -Path "resultado.txt"
```

Esse script mantém a lógica muito simples: lê o arquivo, testa cada alvo e grava uma linha informando se está online ou offline.

A melhoria aqui é que o `Add-Content` fica no final do pipeline, evitando abrir e fechar o arquivo de resultado dentro de cada repetição.

## Boas práticas

- Use nomes DNS quando possível, pois isso ajuda a validar também a resolução de nomes.
- Use IPs quando o objetivo for testar conectividade direta.
- Execute em uma estação com permissão de rede adequada.
- Em redes corporativas, ICMP pode estar bloqueado por firewall; nesse caso, offline nem sempre significa equipamento desligado.
- Para auditorias, salve os relatórios com data e hora.

## Roadmap

- v1.1.0: teste de portas TCP, como 22, 80, 443, 3389 e 5985.
- v1.2.0: exportação HTML com dashboard visual.
- v1.3.0: envio de alerta por Teams, Telegram ou Discord.
- v1.4.0: integração com inventário GLPI/Zabbix.
- v2.0.0: interface TUI/CLI com menu interativo.

## Licença

Este projeto usa licença MIT. Consulte o arquivo `LICENSE`.
