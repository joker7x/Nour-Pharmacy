p = '/downloads/pharmacy-app/app/lib/features/home/home_screen.dart'
s = open(p, encoding='utf-8').read()
start = s.find('                      Panel(\n                        padding: EdgeInsets.zero,')
end = s.find('                      const SizedBox(height: 14),\n                      FilledButton(', start)
if start < 0 or end < 0:
    print('anchor missing', start, end)
else:
    new = '''                      InsetList(
                        children: [
                          if ((summary?.tickets ?? const []).isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(18),
                              child: Text('مفيش فواتير النهاردة',
                                  style: TextStyle(
                                      fontSize: 13, color: palette.muted)),
                            ),
                          for (final ticket
                              in (summary?.tickets ?? const <PosTicket>[])
                                  .take(5))
                            InsetRow(
                              title: 'فاتورة #${ticket.ticketNumber}',
                              subtitle:
                                  '${ticket.time} · ${ticket.lines.length} أصناف',
                              trailing: MoneyText(ticket.grandTotal, size: 15),
                            ),
                        ],
                      ),
'''
    s = s[:start] + new + s[end:]
    open(p, 'w', encoding='utf-8').write(s)
    print('replaced')
