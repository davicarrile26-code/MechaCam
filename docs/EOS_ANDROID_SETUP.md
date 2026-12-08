# Configuração do Epic Online Services (EOS) no Android

O projeto já contém o GD-EOS e bibliotecas GDExtension Android para ARM64 e x86_64. Isso, sozinho, não completa a integração Android: o README do GD-EOS exige também o SDK Android da Epic, o AAR, Gradle e inicialização nativa.

## 1. Credenciais EOS

Os identificadores públicos do produto já estão em `scripts/net/eos_net.gd`. O Client Secret é privado e não deve ser commitado.

No dispositivo/ambiente local, crie `user://eos_credentials.cfg` com:

```ini
[eos]
client_secret = "SEU_CLIENT_SECRET"
```

O jogo lê esse arquivo localmente. O arquivo não deve ser adicionado ao repositório. O exemplo está em `docs/eos_credentials.example.cfg`.

## 2. SDK Android da Epic (necessário)

Baixe no Epic Developer Portal a versão do EOS Android SDK compatível com a versão do GD-EOS usada neste repositório. O README do addon referencia EOS Android SDK 1.16.3 e o arquivo:

`SDK/Bin/Android/static-stdc++/aar/eossdk-StaticSTDC-release.aar`

O SDK Android não está incluído neste repositório. Não substitua o AAR por um arquivo inventado ou de versão diferente.

## 3. Exportação Godot

No Godot 4.6, gere o projeto Gradle Android em `res://android/build` (Export > Android > Use Gradle Build). Configure:

- Min SDK 23 ou superior.
- Dependência do AAR EOS como `implementation files(...)`.
- Dependências Android indicadas pelo README do GD-EOS: appcompat, constraintlayout, security-crypto e browser.
- Permissões INTERNET, ACCESS_NETWORK_STATE e ACCESS_WIFI_STATE.
- O recurso `eos_login_protocol_scheme` com o Client ID público em minúsculas.
- Inicialização do EOSSDK no GodotApp, conforme o README do GD-EOS: carregar `EOSSDK` e chamar `EOSSDK.init(getActivity())`.

O caminho exato do AAR e a integração Gradle devem ser ajustados ao template Android gerado pela versão instalada do Godot. Não há template Gradle Android configurado no repositório neste momento.

## 4. Teste obrigatório

Depois de adicionar o SDK e as credenciais localmente, exporte uma build de teste ARM64 e teste em dois aparelhos/rede móvel e Wi-Fi. A presença das bibliotecas .so não comprova que o relay esteja funcionando.

**Estado atual:** integração EOS e seleção de salas/códigos já existem no código; configuração Android final, Client Secret local e teste real ainda são necessários.
