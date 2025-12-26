# Bank Dashboard (iOS + MockServer)

App iOS nativo em SwiftUI que replica a tela de dashboard bancário (saldo, limite, contas vinculadas, atalhos e lançamentos) consumindo dados de um MockServer em Docker.

## Arquitetura
- **UI:** SwiftUI com navegação simples (tab bar fixo) e estados reativos (`ObservableObject` + `@Published`).
- **Camada de dados:** `AccountViewModel` faz `async/await` em `URLSession` para `http://localhost:1080/account-summary` e aplica fallback local se o mock estiver offline.
- **Mock externo:** MockServer Docker container expõe `/account-summary` com JSON de exemplo (saldo, contas, cofrinhos, lançamentos).
- **Recursos locais:** Assets mínimos (AppIcon placeholder) e permissões ATS abertas para HTTP local (desabilitar em produção).

## Funcionalidades
- Exibir saldo com toggle de visibilidade.
- Mostrar limite de conta, contas vinculadas e atalhos (Pix, Cartões, Conta Global, Investimentos).
- Listar lançamentos com filtros Recentes/Futuros e badge de futuros.
- Pull-to-refresh para recarregar do mock.
- Fallback automático para dados locais se o mock não responder.

## Como rodar
1) MockServer  
```
cd mockserver
docker compose up -d
# teste:
curl http://localhost:1080/account-summary
```
2) App iOS  
```
open InsuranceDashboard.xcodeproj
# escolha um simulador (ex.: iPhone 15) e rode
```
Ou via CLI:  
```
xcodebuild -scheme InsuranceDashboard -destination 'platform=iOS Simulator,name=iPhone 15' build
```

## Estrutura
- `InsuranceDashboard/` – código SwiftUI (UI + ViewModel + modelos).
- `InsuranceDashboard.xcodeproj/` – projeto Xcode.
- `mockserver/` – Docker Compose + expectations JSON.

## Notas
- ATS está liberado para HTTP local; troque para HTTPS e remova exceções em ambientes reais.
- Caso o repositório remoto já tenha README, faça `git pull --rebase` antes de dar push para evitar conflitos.
