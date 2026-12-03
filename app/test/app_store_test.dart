import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visionx/data/app_store.dart';
import 'package:visionx/models/models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = await AppStore.load();
  });

  tearDown(() async {
    await store.flush();
    store.dispose();
  });

  group('Authentification & audit', () {
    test('les comptes de l’équipe peuvent se connecter', () async {
      expect(store.users.length, 5);
      expect(await store.login('dg', 'visionx'), isTrue);
      expect(store.currentUser?.role, UserRole.dg);
      expect(store.audits.first.module, 'Authentification');
      expect(store.audits.first.action, 'Connexion');
    });

    test('un mot de passe incorrect est refusé', () async {
      expect(await store.login('caisse', 'mauvais'), isFalse);
      expect(store.currentUser, isNull);
    });

    test('les actions métier sont journalisées', () async {
      await store.login('travaux', 'visionx');
      store.addClient(name: 'Client Audit');
      expect(
        store.audits.any(
          (entry) => entry.module == 'Clients' && entry.userName.isNotEmpty,
        ),
        isTrue,
      );
    });
  });

  group('Commandes, paiements et factures', () {
    test('un acompte met à jour le solde et la facture', () async {
      await store.login('caisse', 'visionx');
      final client = store.addClient(name: 'Kivu Média');
      final order = store.createOrder(
        clientId: client.id,
        clientName: client.name,
        lines: const [
          OrderLine(description: 'Affiche A3', quantity: 2, unitPrice: 15000),
        ],
      );
      expect(order.total, 30000);

      final payment = store.addPayment(
        sourceType: PaymentSource.commande,
        sourceId: order.id,
        amount: 10000,
        method: PaymentMethod.especes,
        label: 'Acompte',
      );
      expect(payment.amount, 10000);
      expect(store.paidFor(PaymentSource.commande, order.id), 10000);
      expect(store.remainingFor(PaymentSource.commande, order.id), 20000);

      expect(
        () => store.addPayment(
          sourceType: PaymentSource.commande,
          sourceId: order.id,
          amount: 25000,
          method: PaymentMethod.especes,
          label: 'Trop-perçu',
        ),
        throwsStateError,
      );

      final invoice = store.ensureOrderInvoice(order.id);
      expect(invoice.total, 30000);
      expect(store.invoicePaidAmount(invoice), 10000);
      expect(store.invoiceBalance(invoice), 20000);
      expect(store.totalReceivables, 20000);
    });

    test('les paiements divers sont libres mais tracés', () async {
      await store.login('secretariat', 'visionx');
      final payment = store.addPayment(
        sourceType: PaymentSource.divers,
        amount: 7500,
        method: PaymentMethod.mobileMoney,
        label: 'Vente de brouillon',
      );
      expect(payment.sourceId, isNull);
      expect(store.revenueToday, 7500);
      expect(store.audits.first.module, 'Caisse');
    });

    test('une facture existante n’est pas dupliquée', () async {
      await store.login('caisse', 'visionx');
      final order = store.createOrder(
        clientName: 'Client Facture',
        lines: const [
          OrderLine(description: 'Reliure', quantity: 1, unitPrice: 5000),
        ],
      );
      final first = store.ensureOrderInvoice(order.id);
      final second = store.ensureOrderInvoice(order.id);
      expect(first.id, second.id);
      expect(store.invoices.length, 1);
    });
  });

  group('Stock & ventes', () {
    test('une vente diminue le stock et crée un encaissement', () async {
      await store.login('caisse', 'visionx');
      final product = store.addProduct(
        name: 'Clé USB 32 Go',
        category: ProductCategory.accessoires,
        unit: 'pièce',
        purchasePrice: 3000,
        price: 5000,
        stock: 5,
      );
      final sale = store.createSale(
        quantities: {product.id: 2},
        method: PaymentMethod.especes,
      );
      expect(sale.total, 10000);
      expect(store.productById(product.id)?.stock, 3);
      expect(store.paidFor(PaymentSource.vente, sale.id), 10000);
      expect(store.sales.length, 1);
    });

    test('une vente supérieure au stock est refusée', () async {
      await store.login('caisse', 'visionx');
      final product = store.addProduct(
        name: 'Câble HDMI',
        category: ProductCategory.accessoires,
        unit: 'pièce',
        purchasePrice: 2000,
        price: 4500,
        stock: 2,
      );
      expect(
        () => store.createSale(
          quantities: {product.id: 3},
          method: PaymentMethod.carte,
        ),
        throwsStateError,
      );
      expect(store.productById(product.id)?.stock, 2);
      expect(store.sales, isEmpty);
    });

    test('annuler une vente restaure le stock et retire le paiement', () async {
      await store.login('caisse', 'visionx');
      final product = store.addProduct(
        name: 'Souris USB',
        category: ProductCategory.accessoires,
        unit: 'pièce',
        purchasePrice: 4000,
        price: 7000,
        stock: 4,
      );
      final sale = store.createSale(
        quantities: {product.id: 1},
        method: PaymentMethod.especes,
      );
      expect(store.productById(product.id)?.stock, 3);
      store.cancelSale(sale.id, reason: 'Erreur de saisie');
      expect(store.productById(product.id)?.stock, 4);
      expect(store.payments.where((p) => p.sourceId == sale.id), isEmpty);
      expect(store.saleById(sale.id)?.cancelled, isTrue);
    });
  });

  group('Caisse', () {
    test('la clôture calcule le théorique et l’écart', () async {
      await store.login('caisse', 'visionx');
      store.addPayment(
        sourceType: PaymentSource.divers,
        amount: 20000,
        method: PaymentMethod.especes,
        label: 'Encaissement comptoir',
      );
      store.addExpense(
        label: 'Transport coursier',
        category: ExpenseCategory.transport,
        amount: 5000,
      );

      final closure = store.createCashClosure(
        openingFloat: 10000,
        counted: 25000,
        note: 'Comptage du soir',
      );
      expect(closure.cashIn, 20000);
      expect(closure.cashOut, 5000);
      expect(closure.theoretical, 25000);
      expect(closure.difference, 0);
      expect(store.closures.length, 1);
      expect(store.suggestedOpeningFloat, 25000);
      expect(store.audits.any((entry) => entry.module == 'Caisse'), isTrue);
    });
  });

  group('Données', () {
    test('la sauvegarde peut être restaurée', () async {
      await store.login('dg', 'visionx');
      final raw = store.exportBackup();
      store.addClient(name: 'Client temporaire');
      expect(store.clients.any((client) => client.name == 'Client temporaire'),
          isTrue);

      await store.importBackup(raw);
      expect(store.clients.any((client) => client.name == 'Client temporaire'),
          isFalse);
      expect(store.currentUser, isNull);
      expect(store.users.length, 5);
    });

    test('la démonstration ne se charge qu’une fois', () async {
      final before = store.orders.length;
      expect(store.loadDemoData(), isTrue);
      expect(store.orders.length, greaterThan(before));
      expect(store.loadDemoData(), isFalse);
      expect(store.settings.demoLoaded, isTrue);
    });

    test('la réinitialisation des opérations conserve les comptes', () async {
      await store.login('dg', 'visionx');
      store.addClient(name: 'À supprimer');
      final users = store.users.length;
      store.resetOperations();
      expect(store.clients, isEmpty);
      expect(store.orders, isEmpty);
      expect(store.users.length, users);
      expect(store.services, isNotEmpty);
    });
  });
}
