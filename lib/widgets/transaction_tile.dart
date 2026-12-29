import 'package:material_ui/material_ui.dart';
import '../models/transaction.dart';
import '../utils/format.dart';

class TransactionTile extends StatelessWidget {
  final TransactionModel tx;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const TransactionTile({
    super.key,
    required this.tx,
    this.onTap,
    this.onDelete,
  });

  IconData get _icon {
    final c = tx.category.toLowerCase();
    if (tx.isIncome) {
      if (c.contains('gaji')) return Icons.account_balance_wallet_outlined;
      if (c.contains('bonus')) return Icons.card_giftcard_outlined;
      if (c.contains('invest')) return Icons.trending_up_rounded;
      return Icons.south_west_rounded;
    }
    if (c.contains('makan') || c.contains('minum')) return Icons.restaurant_outlined;
    if (c.contains('transport')) return Icons.directions_car_outlined;
    if (c.contains('belanja')) return Icons.shopping_bag_outlined;
    if (c.contains('tagihan') || c.contains('listrik') || c.contains('air')) {
      return Icons.receipt_long_outlined;
    }
    if (c.contains('kesehatan')) return Icons.favorite_border_rounded;
    if (c.contains('pendidikan')) return Icons.school_outlined;
    if (c.contains('hiburan')) return Icons.movie_outlined;
    if (c.contains('rumah')) return Icons.home_outlined;
    return Icons.north_east_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final color = tx.isIncome ? AppColors.income : AppColors.expense;
    final bg = tx.isIncome ? AppColors.incomeBg : AppColors.expenseBg;
    final sign = tx.isIncome ? '+' : '-';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(_icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tx.category,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    tx.note.isNotEmpty ? tx.note : Format.date(tx.date),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$sign ${Format.rupiah(tx.amount)}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  Format.dateShort(tx.date),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
