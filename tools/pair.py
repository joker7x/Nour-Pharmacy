from PIL import Image

pairs = [
    ('home', '/downloads/home.png', '/downloads/rx8/out/01-home.png'),
    ('sale', '/downloads/sale.png', '/downloads/rx8/out/02-sale.png'),
    ('receipt', '/downloads/receipt.png', '/downloads/rx8/out/04-receipt.png'),
    ('purchase', '/downloads/purchase.png', '/downloads/rx8/out/05-purchase.png'),
]

for name, app_path, mock_path in pairs:
    app = Image.open(app_path).convert('RGB')
    mock = Image.open(mock_path).convert('RGB')
    h = 1400
    app = app.resize((int(app.width * h / app.height), h))
    mock = mock.resize((int(mock.width * h / mock.height), h))
    gap = 24
    out = Image.new('RGB', (app.width + mock.width + gap * 3, h + gap * 2), (210, 210, 206))
    out.paste(app, (gap, gap))
    out.paste(mock, (gap * 2 + app.width, gap))
    out.thumbnail((1800, 1800))
    dest = '/downloads/pair-%s.png' % name
    out.save(dest)
    print(dest, out.size)
