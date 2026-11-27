# Primeira Descida

Aplicativo web para montar jogadas de flag football e exportar o wrist coach em PDF. Ainda não existe versão para celular.

## Rodar localmente

```bash
flutter pub get
flutter run -d chrome --web-port=62181
```

Abra `http://localhost:62181`.

Depois do login, a primeira tela é a de times. Quem cria o time vira gerente e recebe um código. Outra pessoa entra com esse código e o gerente aceita ou remove o acesso. Os playbooks ficam dentro do time.

As contas, times e jogadas ficam no Firebase (`primeira-descida`): Authentication com e-mail e senha, e Cloud Firestore em São Paulo. O site publicado usa o Firebase Hosting.

## Estrutura

- `lib/core` — tema e moldura das telas
- `lib/data/models` — jogadas, playbooks, formações e campo
- `lib/data/local` — armazenamento local usado hoje
- `lib/data/remote` — contrato para o Firebase, ainda sem projeto ligado
- `lib/features` — login, times, playbooks, editor de campo, cartão de rotas, PDF e playback

## Build para enviar a testadores

```bash
flutter build web --release
```

A pasta `build/web` pode ser publicada em qualquer hospedagem estática. Com Firebase Hosting, depois de `flutterfire configure`:

```bash
firebase deploy --only hosting
```

## Ligar o Firebase

O pacote do Firebase ainda não entra no projeto de propósito: sem um projeto real, o build web quebra. Quando o projeto existir:

1. Crie o projeto no [Firebase console](https://console.firebase.google.com/).
2. Ative Authentication (e-mail e senha) e Cloud Firestore.
3. Instale o FlutterFire CLI e rode `flutterfire configure` na raiz deste repositório.
4. Adicione `firebase_core`, `firebase_auth` e `cloud_firestore` ao `pubspec.yaml`.
5. Implemente `TaticsBackend` em `lib/data/remote` e troque o `AppStore` por essa implementação em `lib/main.dart`.

Regras iniciais sugeridas: o gerente do time lê e altera os acessos daquele time. Membros ativos leem os playbooks do time. Um pedido com código cria um acesso `pending` até o gerente aceitar.
