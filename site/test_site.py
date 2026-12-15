#!/usr/bin/env python3
"""Dependency-free HTTP and document smoke tests; start the preview server first."""
from html.parser import HTMLParser
import re
from urllib.request import urlopen

BASE = 'http://127.0.0.1:8765/'

class Document(HTMLParser):
    def __init__(self):
        super().__init__()
        self.ids = set()
        self.links = []
        self.lang = False
        self.main = 0
        self.h1 = 0
    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if 'id' in attrs:
            assert attrs['id'] not in self.ids, f"Duplicate id: {attrs['id']}"
            self.ids.add(attrs['id'])
        if tag == 'html': self.lang = attrs.get('lang') == 'en'
        if tag == 'main': self.main += 1
        if tag == 'h1': self.h1 += 1
        if tag == 'a': self.links.append(attrs.get('href', ''))

with urlopen(BASE) as response:
    assert response.status == 200
    html = response.read().decode('utf-8')
with urlopen(BASE + 'styles.css') as response:
    assert response.status == 200
    css = response.read().decode('utf-8')
doc = Document(); doc.feed(html)
assert doc.lang and doc.main == 1 and doc.h1 == 1
assert all(link[1:] in doc.ids for link in doc.links if link.startswith('#'))
allowed_external = {'https://www.linkedin.com/in/josephlozano9', 'mailto:josephlozano9@gmail.com', 'tel:+40771115825'}
assert all(link.startswith('#') or link in allowed_external for link in doc.links)
assert allowed_external.issubset(doc.links)
assert 'experience' in doc.ids and 'Senior VMware Engineer' in html
experience = html.split('<section class="experience', 1)[1].split('</section>', 1)[0]
assert all(term in experience for term in ('Proxmox', 'OpenStack', 'AWS'))
assert 'learning' in experience.lower() and 'familiar' in experience.lower()
assert not any('github.com' in link.lower() for link in doc.links)
assert 'Joseph Lozano' in html and '10+ years' in html
assert 'prefers-reduced-motion' in css and '@media(max-width:540px)' in css
assert 'VMware' in html and not re.search(r'VMware\s+v\d', html, re.IGNORECASE)
assert 'not a claim of a completed deployment' in html
print(f'PASS: HTTP 200 for HTML and CSS; {len(doc.ids)} unique IDs; {len(doc.links)} links valid; semantic landmarks, approved content, responsive and reduced-motion rules present.')
