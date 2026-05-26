# GG Store — Loja de Games Flutter/Dart

Projeto didático para Android Studio, inspirado na apostila **Loja Online Simples com Flutter e Dart** — com temática de loja de periféricos gamer.

 - Cauã Lopes Nobre do Nascimento
 - Escola Técnica Estadual Juscelino Kubitschek de Oliveira
 - Diadema / SP

## O que o app demonstra

- Página Inicial com visual gamer (fundo escuro + roxo/ciano), botões **Ver Produtos** e **Carrinho**.
- Catálogo de periféricos e equipamentos gamer com cards estilizados.
- Página de Detalhes com ID, preço em destaque ciano, estoque, descrição longa, botão **Adicionar ao Carrinho**.
- Carrinho com ID, nome, preço, quantidade, subtotal, frete, impostos e total.
- Validação de estoque: impede compra além do estoque disponível.
- Cancelamento e finalização do pedido.
- Inventário externo em `assets/products.json`.

## Desafios implementados

| # | Desafio | Implementação |
|---|---------|--------------|
| 1 | Produto novo | Adicionados **Webcam HD 1080p** e **Carregador Portátil 20000mAh** ao catálogo. |
| 2 | Frete grátis | Frete grátis para compras acima de **R$ 150,00** (era R$ 300,00). |
| 3 | Campo CEP | CEP de cobrança (`billingZip`) e CEP de entrega (`shippingZip`) são campos separados e claramente rotulados na `CheckoutPage`. |
| 4 | Tela de confirmação | Classe `ConfirmacaoPedidoPage` criada. Navega para ela após confirmar o pedido, exibindo o número GG-XXXXXX, lista de itens comprados e botões de retorno. |

## Produtos no catálogo

| ID | Produto | Preço |
|----|---------|-------|
| GAME-001 | Controle Pro DualEdge | R$ 299,90 |
| GAME-002 | Headset Gamer SoundBlast 7.1 | R$ 249,90 |
| GAME-003 | Mouse Gamer HyperClick 16K | R$ 189,90 |
| GAME-004 | Teclado Mecânico RGB TactilForce | R$ 349,90 |
| GAME-005 | Monitor Gamer UltraSmooth 165Hz | R$ 1.299,90 |
| GAME-006 | Cadeira Gamer ErgoKing X | R$ 899,90 |
| GAME-007 | SSD NVMe GamerDrive 1TB | R$ 399,90 |

## Como executar no Android Studio

1. Extraia o arquivo ZIP.
2. Abra a pasta `loja_online_simples_flutter_aprimorado` no Android Studio.
3. Confirme que o Flutter SDK está configurado.
4. Execute:

```bash
flutter pub get
flutter run
```

## Estrutura principal

```text
lib/main.dart             Código completo do aplicativo (tema gamer)
assets/products.json      Catálogo de periféricos gamer (7 produtos)
pubspec.yaml              Configuração do projeto Flutter
```

## Observação pedagógica

Este app usa dados em memória e JSON local. Em um projeto profissional, o catálogo poderia ser integrado a uma API de e-commerce ou banco de dados como Supabase/PostgreSQL.
