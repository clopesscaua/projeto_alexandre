
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

void main() {
  runApp(const LojaOnlineApp());
}

/// Modelo de dados do produto.
///
/// Os produtos são carregados do arquivo externo assets/products.json.
/// Isso deixa o exemplo mais organizado e aproxima o projeto de uma situação real,
/// em que os dados poderiam vir de um banco de dados ou API.
class Product {
  final String id;
  final String name;
  final double price;
  final int stock;
  final String icon;
  final String shortDescription;
  final String longDescription;

  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.stock,
    required this.icon,
    required this.shortDescription,
    required this.longDescription,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String,
      name: json['name'] as String,
      price: (json['price'] as num).toDouble(),
      stock: json['stock'] as int,
      icon: json['icon'] as String,
      shortDescription: json['shortDescription'] as String,
      longDescription: json['longDescription'] as String,
    );
  }
}

/// Controlador central do aplicativo.
///
/// Esta classe guarda os produtos, o carrinho e o número de confirmação.
/// Ela usa ChangeNotifier para avisar as telas quando algum valor muda.
class StoreController extends ChangeNotifier {
  final Map<String, int> _cart = <String, int>{};

  List<Product> products = <Product>[];
  bool loading = true;
  String? loadError;
  String? confirmationNumber;

  Future<void> loadProducts() async {
    try {
      final String jsonText = await rootBundle.loadString('assets/products.json');
      final List<dynamic> decoded = json.decode(jsonText) as List<dynamic>;
      products = decoded
          .map((dynamic item) => Product.fromJson(item as Map<String, dynamic>))
          .toList();
      loading = false;
      notifyListeners();
    } catch (error) {
      loading = false;
      loadError = 'Não foi possível carregar o inventário: $error';
      notifyListeners();
    }
  }

  Map<String, int> get cart => Map.unmodifiable(_cart);

  int get cartItemCount => _cart.values.fold(0, (int total, int q) => total + q);

  Product productById(String id) => products.firstWhere((Product product) => product.id == id);

  int quantityOf(String productId) => _cart[productId] ?? 0;

  List<Product> get cartProducts => _cart.keys.map(productById).toList();

  bool addToCart(Product product) {
    final int nextQuantity = quantityOf(product.id) + 1;
    if (nextQuantity > product.stock) {
      return false;
    }
    _cart[product.id] = nextQuantity;
    confirmationNumber = null;
    notifyListeners();
    return true;
  }

  bool updateQuantity(Product product, int quantity) {
    if (quantity < 0) return true;
    if (quantity > product.stock) return false;

    if (quantity == 0) {
      _cart.remove(product.id);
    } else {
      _cart[product.id] = quantity;
    }
    confirmationNumber = null;
    notifyListeners();
    return true;
  }

  void cancelOrder() {
    _cart.clear();
    confirmationNumber = null;
    notifyListeners();
  }

  String finishOrder() {
    final String number = 'GG-${100000 + Random().nextInt(900000)}';
    confirmationNumber = number;
    _cart.clear();
    notifyListeners();
    return number;
  }

  double get subtotal {
    double total = 0;
    _cart.forEach((String productId, int quantity) {
      total += productById(productId).price * quantity;
    });
    return total;
  }

  /// Regra de frete: grátis para compras acima de R$ 150,00.
  /// Desafio 2: alterado de R$ 300,00 para R$ 150,00.
  double get shipping => subtotal == 0 ? 0 : (subtotal >= 150 ? 0 : 29.90);

  /// Imposto simulado para fins didáticos.
  double get taxes => subtotal * 0.10;

  double get total => subtotal + shipping + taxes;
}

class LojaOnlineApp extends StatefulWidget {
  const LojaOnlineApp({super.key});

  @override
  State<LojaOnlineApp> createState() => _LojaOnlineAppState();
}

class _LojaOnlineAppState extends State<LojaOnlineApp> {
  final StoreController controller = StoreController();

  @override
  void initState() {
    super.initState();
    controller.loadProducts();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Brinquedoteca',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
        scaffoldBackgroundColor: const Color(0xFF120A00),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.surface,
          foregroundColor: Colors.white,
          centerTitle: false,
          elevation: 0,
        ),
      ),
      home: AnimatedBuilder(
        animation: controller,
        builder: (BuildContext context, Widget? child) {
          if (controller.loading) {
            return const LoadingPage();
          }
          if (controller.loadError != null) {
            return ErrorPage(message: controller.loadError!);
          }
          return HomePage(controller: controller);
        },
      ),
    );
  }
}

/// Paleta de cores com temática gamer (escuro + roxo/ciano neon).
class AppColors {
  static const Color primary = Color(0xFFFF6B00);       // roxo vibrante
  static const Color primaryLight = Color(0xFFFFB347);  // roxo claro
  static const Color accent = Color(0xFFFFD700);        // ciano neon
  static const Color surface = Color(0xFF2A1A0E);       // superfície escura
  static const Color card = Color(0xFF1E1208);          // card escuro
  static const Color success = Color(0xFF10B981);       // verde
  static const Color warning = Color(0xFFEF4444);       // vermelho
  static const Color textPrimary = Color(0xFFF1F5F9);   // texto claro
  static const Color textSecondary = Color(0xFF94A3B8); // texto secundário
}

class LoadingPage extends StatelessWidget {
  const LoadingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF120A00),
      body: Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
    );
  }
}

class ErrorPage extends StatelessWidget {
  final String message;

  const ErrorPage({required this.message, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF120A00),
      appBar: AppBar(title: const Text('Erro')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textPrimary)),
        ),
      ),
    );
  }
}

class StoreAppBar extends StatelessWidget implements PreferredSizeWidget {
  final StoreController controller;
  final String title;
  final bool showBack;

  const StoreAppBar({
    required this.controller,
    required this.title,
    this.showBack = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: showBack,
      iconTheme: const IconThemeData(color: AppColors.textPrimary),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.toys, color: AppColors.accent, size: 22),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        ],
      ),
      actions: <Widget>[
        AnimatedBuilder(
          animation: controller,
          builder: (BuildContext context, Widget? child) {
            return Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Badge(
                label: Text('${controller.cartItemCount}'),
                isLabelVisible: controller.cartItemCount > 0,
                backgroundColor: AppColors.accent,
                child: IconButton(
                  tooltip: 'Carrinho',
                  icon: const Icon(Icons.shopping_cart, color: AppColors.textPrimary),
                  onPressed: () => openCart(context, controller),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

void openCart(BuildContext context, StoreController controller) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => CartPage(controller: controller)),
  );
}

void openProducts(BuildContext context, StoreController controller, {bool replace = false}) {
  final MaterialPageRoute<void> route = MaterialPageRoute<void>(
    builder: (_) => ProductsPage(controller: controller),
  );
  if (replace) {
    Navigator.pushReplacement(context, route);
  } else {
    Navigator.push(context, route);
  }
}

void showAppMessage(BuildContext context, String message, {bool success = false}) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: success ? AppColors.success : AppColors.surface,
      content: Text(message, style: const TextStyle(color: AppColors.textPrimary)),
    ),
  );
}

/// Passo 1 – Página Inicial.
class HomePage extends StatelessWidget {
  final StoreController controller;

  const HomePage({required this.controller, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF120A00),
      appBar: StoreAppBar(controller: controller, title: 'Brinquedoteca'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            const GameHeroBanner(),
            const SizedBox(height: 20),
            RichText(
              textAlign: TextAlign.center,
              text: const TextSpan(
                children: <InlineSpan>[
                  TextSpan(
                    text: 'Bem-vindo à ',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  TextSpan(
                    text: 'Brinquedoteca',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.accent),
                  ),
                  TextSpan(
                    text: '!',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Os melhores brinquedos para divertir, aprender e criar! Para bebês, crianças e toda a família.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: AppColors.textSecondary, height: 1.5),
            ),
            const SizedBox(height: 24),
            _GlowButton(
              label: 'Ver Produtos',
              icon: Icons.storefront_outlined,
              onPressed: () => openProducts(context, controller),
            ),
            const SizedBox(height: 12),
            _OutlineButton(
              label: 'Carrinho',
              icon: Icons.shopping_cart_outlined,
              onPressed: () => openCart(context, controller),
            ),
            const SizedBox(height: 20),
            const _DidacticNote(
              title: 'O que esta tela ensina?',
              text: 'A Página Inicial apresenta o app, mostra o objetivo da loja e oferece acesso rápido aos produtos e ao carrinho.',
            ),
          ],
        ),
      ),
    );
  }
}

class GameHeroBanner extends StatelessWidget {
  const GameHeroBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withOpacity(0.4), width: 1),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: <Widget>[
          _HeroIcon(icon: Icons.toys, color: AppColors.accent),
          _HeroIcon(icon: Icons.child_care, color: AppColors.primaryLight),
          _HeroIcon(icon: Icons.stars, color: AppColors.accent),
        ],
      ),
    );
  }
}

class _HeroIcon extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _HeroIcon({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 84,
      height: 84,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.5), width: 1),
      ),
      child: Icon(icon, size: 42, color: color),
    );
  }
}

class _GlowButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  const _GlowButton({required this.label, required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 0,
      ),
      icon: Icon(icon),
      label: Text(label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      onPressed: onPressed,
    );
  }
}

class _OutlineButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  const _OutlineButton({required this.label, required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.accent,
        minimumSize: const Size.fromHeight(54),
        side: const BorderSide(color: AppColors.accent, width: 1.2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: Icon(icon),
      label: Text(label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      onPressed: onPressed,
    );
  }
}

/// Passo 2 – Página de Produtos.
class ProductsPage extends StatelessWidget {
  final StoreController controller;

  const ProductsPage({required this.controller, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF120A00),
      appBar: StoreAppBar(controller: controller, title: 'Brinquedoteca', showBack: true),
      body: AnimatedBuilder(
        animation: controller,
        builder: (BuildContext context, Widget? child) {
          return ListView(
            padding: const EdgeInsets.all(14),
            children: <Widget>[
              const _PageHeader(
                title: 'Catálogo de Produtos',
                subtitle: 'Escolha um item e toque em Selecionar para ver detalhes.',
              ),
              for (final Product product in controller.products)
                ProductCard(
                  product: product,
                  onSelect: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => ProductDetailsPage(controller: controller, product: product),
                      ),
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onSelect;

  const ProductCard({required this.product, required this.onSelect, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withOpacity(0.25), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: <Widget>[
            ProductIconWidget(product: product, size: 72),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary)),
                  const SizedBox(height: 4),
                  Text(product.shortDescription, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 6),
                  Text('Estoque: ${product.stock}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(
                  formatMoney(product.price),
                  style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                  onPressed: onSelect,
                  child: const Text('Selecionar', style: TextStyle(fontSize: 13)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Passo 3 – Detalhes do Produto.
class ProductDetailsPage extends StatelessWidget {
  final StoreController controller;
  final Product product;

  const ProductDetailsPage({required this.controller, required this.product, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF120A00),
      appBar: StoreAppBar(controller: controller, title: 'Brinquedoteca', showBack: true),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: <Widget>[
          Container(
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.primary.withOpacity(0.3)),
            ),
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ProductIconWidget(product: product, size: 120),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        product.name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 6),
                      Text('ID: ${product.id}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      const SizedBox(height: 8),
                      Text(product.shortDescription, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                      const SizedBox(height: 14),
                      Text(
                        formatMoney(product.price),
                        style: const TextStyle(color: AppColors.accent, fontSize: 26, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          const Icon(Icons.check_circle, color: AppColors.success, size: 16),
                          const SizedBox(width: 6),
                          Text('Estoque: ${product.stock} un.', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('Descrição', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          Text(product.longDescription, style: const TextStyle(color: AppColors.textSecondary, height: 1.55, fontSize: 14)),
          const SizedBox(height: 24),
          _GlowButton(
            icon: Icons.add_shopping_cart,
            label: 'Adicionar ao Carrinho',
            onPressed: () {
              final bool added = controller.addToCart(product);
              if (added) {
                showAppMessage(context, '${product.name} adicionado ao carrinho!', success: true);
              } else {
                showAppMessage(context, 'Quantidade excede o estoque disponível.');
              }
            },
          ),
          const SizedBox(height: 10),
          _OutlineButton(
            icon: Icons.arrow_back,
            label: 'Ver Mais Produtos',
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(height: 20),
          const _DidacticNote(
            title: 'Regra de negócio',
            text: 'O botão Adicionar ao Carrinho só funciona se a quantidade não ultrapassar o estoque disponível.',
          ),
        ],
      ),
    );
  }
}

/// Passo 4 – Carrinho de Compras.
class CartPage extends StatelessWidget {
  final StoreController controller;

  const CartPage({required this.controller, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF120A00),
      appBar: StoreAppBar(controller: controller, title: 'Brinquedoteca', showBack: true),
      body: AnimatedBuilder(
        animation: controller,
        builder: (BuildContext context, Widget? child) {
          return ListView(
            padding: const EdgeInsets.all(14),
            children: <Widget>[
              _PageHeader(
                title: 'Carrinho (${controller.cartItemCount} itens)',
                subtitle: 'Revise os produtos e ajuste as quantidades.',
              ),
              if (controller.cartProducts.isEmpty)
                const _EmptyCartCard()
              else ...<Widget>[
                for (final Product product in controller.cartProducts)
                  CartItemCard(controller: controller, product: product),
                const SizedBox(height: 8),
                SummaryCard(controller: controller),
              ],
              const SizedBox(height: 16),
              _GlowButton(
                icon: Icons.lock_outline,
                label: 'Finalizar Pedido',
                onPressed: controller.cartProducts.isEmpty
                    ? () => showAppMessage(context, 'Adicione produtos ao carrinho primeiro.')
                    : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(builder: (_) => CheckoutPage(controller: controller)),
                        );
                      },
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  foregroundColor: AppColors.warning,
                  side: const BorderSide(color: AppColors.warning),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Cancelar Pedido'),
                onPressed: () {
                  controller.cancelOrder();
                  showAppMessage(context, 'Pedido cancelado. Carrinho zerado.');
                },
              ),
              const SizedBox(height: 10),
              _OutlineButton(
                icon: Icons.shopping_bag_outlined,
                label: 'Ver Mais Produtos',
                onPressed: () => openProducts(context, controller, replace: true),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _EmptyCartCard extends StatelessWidget {
  const _EmptyCartCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
      ),
      padding: const EdgeInsets.all(28),
      child: Column(
        children: <Widget>[
          Icon(Icons.shopping_cart_outlined, size: 60, color: AppColors.textSecondary.withOpacity(0.5)),
          const SizedBox(height: 12),
          const Text('Carrinho vazio', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          const Text('Adicione produtos ao carrinho para continuar.', style: TextStyle(color: AppColors.textSecondary), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class CartItemCard extends StatelessWidget {
  final StoreController controller;
  final Product product;

  const CartItemCard({required this.controller, required this.product, super.key});

  @override
  Widget build(BuildContext context) {
    final int quantity = controller.quantityOf(product.id);
    final double itemSubtotal = product.price * quantity;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
      ),
      padding: const EdgeInsets.all(10),
      child: Row(
        children: <Widget>[
          ProductIconWidget(product: product, size: 60),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('ID: ${product.id}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary)),
                Text(formatMoney(product.price), style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                const SizedBox(height: 6),
                QuantityControl(
                  quantity: quantity,
                  onDecrease: () => controller.updateQuantity(product, quantity - 1),
                  onIncrease: () {
                    final bool ok = controller.updateQuantity(product, quantity + 1);
                    if (!ok) {
                      showAppMessage(context, 'Estoque disponível: ${product.stock} unidades.');
                    }
                  },
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              const Text('Subtotal', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              Text(formatMoney(itemSubtotal), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.accent)),
            ],
          ),
        ],
      ),
    );
  }
}

class QuantityControl extends StatelessWidget {
  final int quantity;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  const QuantityControl({
    required this.quantity,
    required this.onDecrease,
    required this.onIncrease,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.primary.withOpacity(0.5)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          InkWell(
            onTap: onDecrease,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Icon(Icons.remove, size: 18, color: AppColors.primaryLight),
            ),
          ),
          Container(
            width: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.symmetric(vertical: BorderSide(color: AppColors.primary.withOpacity(0.5))),
            ),
            child: Text('$quantity', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          ),
          InkWell(
            onTap: onIncrease,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Icon(Icons.add, size: 18, color: AppColors.primaryLight),
            ),
          ),
        ],
      ),
    );
  }
}

class SummaryCard extends StatelessWidget {
  final StoreController controller;

  const SummaryCard({required this.controller, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withOpacity(0.3)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Text('Resumo da compra', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary)),
          const SizedBox(height: 10),
          SummaryRow(label: 'Subtotal', value: formatMoney(controller.subtotal)),
          SummaryRow(
            label: controller.shipping == 0 ? 'Frete (Grátis acima de R\$150)' : 'Frete',
            value: controller.shipping == 0 ? 'Grátis' : formatMoney(controller.shipping),
          ),
          SummaryRow(label: 'Impostos (10%)', value: formatMoney(controller.taxes)),
          const Divider(color: Color(0xFF2D2D4E)),
          SummaryRow(label: 'Total', value: formatMoney(controller.total), highlight: true),
        ],
      ),
    );
  }
}

class SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const SummaryRow({required this.label, required this.value, this.highlight = false, super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(label, style: TextStyle(fontSize: highlight ? 16 : 14, color: AppColors.textSecondary, fontWeight: highlight ? FontWeight.bold : FontWeight.normal)),
          Text(value, style: TextStyle(fontSize: highlight ? 18 : 14, color: highlight ? AppColors.accent : AppColors.textPrimary, fontWeight: highlight ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }
}

/// Passo 5 – Finalização do Pedido.
class CheckoutPage extends StatefulWidget {
  final StoreController controller;

  const CheckoutPage({required this.controller, super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  final TextEditingController billingName = TextEditingController(text: 'João da Silva');
  final TextEditingController billingStreet = TextEditingController(text: 'Rua das Flores, 123');
  final TextEditingController billingCity = TextEditingController(text: 'São Paulo');
  final TextEditingController billingState = TextEditingController(text: 'SP');
  // Desafio 3: campo CEP de cobrança separado.
  final TextEditingController billingZip = TextEditingController(text: '01234-567');
  final TextEditingController billingPhone = TextEditingController(text: '(11) 99999-9999');

  final TextEditingController shippingName = TextEditingController(text: 'João da Silva');
  final TextEditingController shippingStreet = TextEditingController(text: 'Rua das Flores, 123');
  final TextEditingController shippingCity = TextEditingController(text: 'São Paulo');
  final TextEditingController shippingState = TextEditingController(text: 'SP');
  // Desafio 3: campo CEP de entrega separado.
  final TextEditingController shippingZip = TextEditingController(text: '01234-567');

  bool useSameAddress = true;

  @override
  void dispose() {
    billingName.dispose(); billingStreet.dispose(); billingCity.dispose();
    billingState.dispose(); billingZip.dispose(); billingPhone.dispose();
    shippingName.dispose(); shippingStreet.dispose(); shippingCity.dispose();
    shippingState.dispose(); shippingZip.dispose();
    super.dispose();
  }

  void copyBillingToShipping() {
    shippingName.text = billingName.text;
    shippingStreet.text = billingStreet.text;
    shippingCity.text = billingCity.text;
    shippingState.text = billingState.text;
    shippingZip.text = billingZip.text;
  }

  void confirmOrder() {
    if (widget.controller.cartProducts.isEmpty) {
      showAppMessage(context, 'O carrinho está vazio. Adicione produtos antes de finalizar.');
      return;
    }
    if (!(formKey.currentState?.validate() ?? false)) {
      showAppMessage(context, 'Preencha corretamente os endereços de cobrança e entrega.');
      return;
    }
    if (useSameAddress) copyBillingToShipping();
    final String number = widget.controller.finishOrder();
    // Desafio 4: navegar para a tela de confirmação.
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ConfirmacaoPedidoPage(
          controller: widget.controller,
          orderNumber: number,
          orderProducts: List<Product>.from(widget.controller.cartProducts),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF120A00),
      appBar: StoreAppBar(controller: widget.controller, title: 'Brinquedoteca', showBack: true),
      body: AnimatedBuilder(
        animation: widget.controller,
        builder: (BuildContext context, Widget? child) {
          return Form(
            key: formKey,
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: <Widget>[
                const _PageHeader(
                  title: 'Finalização do Pedido',
                  subtitle: 'Informe os endereços, revise o resumo e confirme a compra.',
                ),
                _AddressSection(
                  title: 'Endereço de cobrança',
                  icon: Icons.location_on,
                  controllers: <TextEditingController>[billingName, billingStreet, billingCity, billingState, billingZip, billingPhone],
                  labels: const <String>['Nome', 'Rua e número', 'Cidade', 'UF', 'CEP de cobrança', 'Telefone'],
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                  ),
                  child: CheckboxListTile(
                    value: useSameAddress,
                    activeColor: AppColors.primary,
                    checkColor: Colors.white,
                    onChanged: (bool? value) {
                      setState(() {
                        useSameAddress = value ?? false;
                        if (useSameAddress) copyBillingToShipping();
                      });
                    },
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text('Usar o mesmo endereço de cobrança', style: TextStyle(color: AppColors.textPrimary)),
                  ),
                ),
                if (!useSameAddress) ...<Widget>[
                  const SizedBox(height: 12),
                  _AddressSection(
                    title: 'Endereço de entrega',
                    icon: Icons.local_shipping,
                    controllers: <TextEditingController>[shippingName, shippingStreet, shippingCity, shippingState, shippingZip],
                    labels: const <String>['Nome', 'Rua e número', 'Cidade', 'UF', 'CEP de entrega'],
                  ),
                ],
                const SizedBox(height: 12),
                _CheckoutOrderSummary(controller: widget.controller),
                const SizedBox(height: 12),
                _GlowButton(
                  icon: Icons.lock_outline,
                  label: 'Confirmar Pedido',
                  onPressed: confirmOrder,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AddressSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<TextEditingController> controllers;
  final List<String> labels;

  const _AddressSection({
    required this.title,
    required this.icon,
    required this.controllers,
    required this.labels,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withOpacity(0.25)),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, color: AppColors.accent, size: 20),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < controllers.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TextFormField(
                controller: controllers[i],
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  labelText: labels[i],
                  labelStyle: const TextStyle(color: AppColors.textSecondary),
                  border: OutlineInputBorder(borderSide: BorderSide(color: AppColors.primary.withOpacity(0.4))),
                  enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: AppColors.primary.withOpacity(0.3))),
                  focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: AppColors.accent)),
                  filled: true,
                  fillColor: AppColors.surface,
                  isDense: true,
                ),
                validator: (String? value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Campo obrigatório';
                  }
                  return null;
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _CheckoutOrderSummary extends StatelessWidget {
  final StoreController controller;

  const _CheckoutOrderSummary({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withOpacity(0.3)),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text('Resumo do pedido', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary)),
          const SizedBox(height: 10),
          for (final Product product in controller.cartProducts)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: <Widget>[
                  ProductIconWidget(product: product, size: 38),
                  const SizedBox(width: 8),
                  Expanded(child: Text('${product.name}\nQtd: ${controller.quantityOf(product.id)}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13))),
                  Text(formatMoney(product.price * controller.quantityOf(product.id)), style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 13)),
                ],
              ),
            ),
          const Divider(color: Color(0xFF2D2D4E)),
          SummaryRow(label: 'Subtotal', value: formatMoney(controller.subtotal)),
          SummaryRow(
            label: controller.shipping == 0 ? 'Frete (Grátis)' : 'Frete',
            value: controller.shipping == 0 ? 'Grátis' : formatMoney(controller.shipping),
          ),
          SummaryRow(label: 'Impostos (10%)', value: formatMoney(controller.taxes)),
          SummaryRow(label: 'Total', value: formatMoney(controller.total), highlight: true),
        ],
      ),
    );
  }
}

/// Desafio 4 – Tela de Confirmação do Pedido.
class ConfirmacaoPedidoPage extends StatelessWidget {
  final StoreController controller;
  final String orderNumber;
  final List<Product> orderProducts;

  const ConfirmacaoPedidoPage({
    required this.controller,
    required this.orderNumber,
    required this.orderProducts,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF120A00),
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        automaticallyImplyLeading: false,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.sports_esports, color: AppColors.accent, size: 22),
            SizedBox(width: 8),
            Text('Brinquedoteca', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: <Widget>[
            const SizedBox(height: 20),
            // Ícone de sucesso com temática gamer
            Center(
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.15),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.success, width: 2),
                ),
                child: const Icon(Icons.check, size: 58, color: AppColors.success),
              ),
            ),
            const SizedBox(height: 20),
            RichText(
              textAlign: TextAlign.center,
              text: const TextSpan(
                children: <InlineSpan>[
                  TextSpan(
                    text: '🎉 ',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.accent),
                  ),
                  TextSpan(
                    text: 'Pedido confirmado!',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Sua compra foi realizada com sucesso. Diversão garantida! 🧸',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 24),
            // Número do pedido em destaque
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.accent, width: 1.5),
              ),
              child: Column(
                children: <Widget>[
                  const Text('Número do Pedido', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  const SizedBox(height: 8),
                  Text(
                    orderNumber,
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.accent, letterSpacing: 2),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // Itens comprados (snapshot antes de limpar o carrinho)
            Container(
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.primary.withOpacity(0.3)),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text('Itens do pedido', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary)),
                  const SizedBox(height: 12),
                  for (final Product product in orderProducts)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: <Widget>[
                          ProductIconWidget(product: product, size: 38),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              product.name,
                              style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w500, fontSize: 13),
                            ),
                          ),
                          Text(
                            formatMoney(product.price),
                            style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const _DidacticNote(
              title: 'Desafio 4 – Tela de confirmação',
              text: 'Esta tela exibe o número do pedido após a finalização. Em um app real, ela enviaria um e-mail de confirmação e mostraria o rastreamento da entrega.',
            ),
            const SizedBox(height: 24),
            _GlowButton(
              icon: Icons.home_outlined,
              label: 'Voltar ao Início',
              onPressed: () {
                Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
              },
            ),
            const SizedBox(height: 10),
            _OutlineButton(
              icon: Icons.shopping_bag_outlined,
              label: 'Ver Mais Produtos',
              onPressed: () {
                Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
                Future<void>.delayed(Duration.zero, () {
                  // ignore: use_build_context_synchronously
                  openProducts(context, controller);
                });
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _PageHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _PageHeader({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        ],
      ),
    );
  }
}

class _DidacticNote extends StatelessWidget {
  final String title;
  final String text;

  const _DidacticNote({required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withOpacity(0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(Icons.school, color: AppColors.primaryLight, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  TextSpan(text: '$title\n', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryLight)),
                  TextSpan(text: text, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ProductIconWidget extends StatelessWidget {
  final Product product;
  final double size;

  const ProductIconWidget({required this.product, required this.size, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(size * 0.2),
        border: Border.all(color: AppColors.primary.withOpacity(0.4)),
      ),
      child: Icon(productIcon(product.icon), size: size * 0.52, color: AppColors.accent),
    );
  }
}

IconData productIcon(String icon) {
  switch (icon) {
    case 'doll':
      return Icons.face_retouching_natural;
    case 'car':
      return Icons.directions_car;
    case 'blocks':
      return Icons.view_module;
    case 'teddy':
      return Icons.child_care;
    case 'clay':
      return Icons.palette;
    case 'puzzle':
      return Icons.extension;
    case 'track':
      return Icons.alt_route;
    default:
      return Icons.toys;
  }
}

String formatMoney(double value) {
  return 'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';
}
