# Painel de Velocímetros Realista (MTA:SA)

Resource client-side para MTA:SA com painel animado contendo:

- Velocímetro (KM/H)
- RPM simulado
- Barra de temperatura
- Barra de combustível
- Indicadores no mostrador: bateria, setas esquerda/direita e freio de mão

## Instalação

1. Copie a pasta para `resources` do seu servidor MTA.
2. No console do servidor:
   - `refresh`
   - `start nome-da-resource`

## Controles

- `Q`: seta esquerda liga/desliga
- `E`: seta direita liga/desliga
- `L`: desliga ambas as setas
- `Space` (padrão MTA): freio de mão

## Dados de combustível

O script usa `setElementData(vehicle, "hud:fuel", valor)` para persistir o combustível durante a sessão.
Se não existir valor, começa em `100`.
