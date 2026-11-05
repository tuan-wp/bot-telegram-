#!/usr/bin/env python3
import ast
import base64
from collections import Counter
from datetime import datetime
from fractions import Fraction
from html.parser import HTMLParser
from io import BytesIO
import json
from html import unescape
import math
import re
import shutil
import subprocess
import sys
import time
import unicodedata
from urllib.parse import urljoin, urlsplit, urlencode
import uuid
import sqlite3
import random
import string
import telebot
from telebot.types import InlineKeyboardMarkup, InlineKeyboardButton

try:
    from curl_cffi import requests
    from PIL import Image, ImageOps, ImageFilter
except ImportError:
    raise SystemExit('Cài thư viện: pip install curl_cffi Pillow pyTelegramBotAPI quickjs')

# ================= CẤU HÌNH BOT TELEGRAM =================
BOT_TOKEN = "8369121373:AAFtPYs_giNSoboWdc_184amjt6vrg1sU_4"
ADMIN_ID = 7571059145  # Thay bằng Telegram ID số của bạn
COST_PER_USE = 100     # Số xu trừ mỗi lần vượt link

bot = telebot.TeleBot(BOT_TOKEN)

# ================= CƠ SỞ DỮ LIỆU (SQLITE) =================
def init_db():
    conn = sqlite3.connect("database.db")
    cursor = conn.cursor()
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS users (
            user_id INTEGER PRIMARY KEY,
            balance INTEGER DEFAULT 0
        )
    """)
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS giftcodes (
            code TEXT PRIMARY KEY,
            amount INTEGER,
            max_uses INTEGER DEFAULT 10,
            used_count INTEGER DEFAULT 0
        )
    """)
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS code_usages (
            code TEXT,
            user_id INTEGER,
            PRIMARY KEY (code, user_id)
        )
    """)
    conn.commit()
    conn.close()

init_db()


def get_user_balance(user_id):
    conn = sqlite3.connect("database.db")
    cursor = conn.cursor()
    cursor.execute("SELECT balance FROM users WHERE user_id = ?", (user_id,))
    row = cursor.fetchone()
    if row is None:
        cursor.execute("INSERT INTO users (user_id, balance) VALUES (?, ?)", (user_id, 0))
        conn.commit()
        balance = 0
    else:
        balance = row[0]
    conn.close()
    return balance

def update_user_balance(user_id, amount):
    conn = sqlite3.connect("database.db")
    cursor = conn.cursor()
    cursor.execute("INSERT INTO users (user_id, balance) VALUES (?, ?) ON CONFLICT(user_id) DO UPDATE SET balance = balance + ?", (user_id, amount, amount))
    conn.commit()
    conn.close()


# ================= CODE GỐC ONTOP_3.PY =================

def log(text):
    print(text, flush=True)


def compact(value):
    return json.dumps(value, ensure_ascii=False, separators=(',', ':'), allow_nan=False)


def js_int(text):
    m = re.match(r'^\s*([+-]?\d+)', str(text))
    return int(m[1]) if m else math.nan


def get(session, url, **kwargs):
    r = session.get(url, **kwargs)
    if r.status_code >= 400:
        host=urlsplit(r.url).hostname or urlsplit(url).hostname
        blocked=any(marker in r.text.lower() for marker in
                    ('cloudflare','cf-chl-','just a moment','attention required'))
        reason='Cloudflare chặn kết nối từ server' if blocked else 'máy chủ từ chối request'
        raise ValueError(f'Tải {host}{urlsplit(r.url).path}: HTTP {r.status_code} — {reason}.')
    return r


class Scripts(HTMLParser):
    def __init__(self):
        super().__init__()
        self.urls = []

    def handle_starttag(self, tag, attrs):
        if tag.lower() == 'script':
            self.urls.extend(v for k, v in attrs if k == 'src' and v)


def decode_config(source):
    m = re.search(r'function\s+(\w+)\(\w+,\w+\)\{\w+-=(\d+);return\s+(\w+)\(\)\[\w+\]\}', source)
    if not m:
        raise ValueError('traffic.js đã đổi scheme decoder.')
    name, offset, array_name = m.groups()
    offset = int(offset)
    definition = re.search(r'function\s+' + re.escape(array_name) + r'\(\)\{const\s+\w+=', source)
    if not definition:
        raise ValueError('Không tìm thấy string array.')
    text = source[definition.end():]
    if not text.startswith('['):
        raise ValueError('String array không hợp lệ.')
    strings, cursor = [], 1
    token_re = re.compile(r'''"(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*' ''', re.X)
    while cursor < len(text) and text[cursor] != ']':
        token = token_re.match(text, cursor)
        if not token:
            raise ValueError('Không parse được string array.')
        raw = token[0]
        strings.append(json.loads(raw) if raw.startswith('"') else ast.literal_eval(raw))
        cursor = token.end()
        if text[cursor] == ',':
            cursor += 1
    checksum = ('312e3===parseInt(A(26288))/1+parseInt(A(5211))/2+'
                '-parseInt(A(5218))/3+-parseInt(A(35243))/4*(parseInt(A(29577))/5)+'
                '-parseInt(A(22997))/6+-parseInt(A(3770))/7*(parseInt(A(37137))/8)+'
                'parseInt(A(30489))/9*(parseInt(A(36845))/10)')
    if checksum not in source:
        raise ValueError('traffic.js đổi checksum; cần cập nhật decoder.')
    count = len(strings)
    for rotation in range(count):
        def n(index):
            return js_int(strings[(index - offset + rotation) % count])
        value = (n(26288)+n(5211)/2-n(5218)/3-n(35243)/4*(n(29577)/5)
                 -n(22997)/6-n(3770)/7*(n(37137)/8)+n(30489)/9*(n(36845)/10))
        if value == 312000:
            break
    else:
        raise ValueError('Không giải được rotation.')
    def decode(index):
        index = int(index)-offset
        if not 0 <= index < count:
            raise ValueError('Decoder index ngoài mảng.')
        return strings[(index+rotation) % count]
    aliases = {name, *re.findall(r'(\w+)=' + re.escape(name) + r'\b', source)}
    calls = '(?:' + '|'.join(map(re.escape, aliases)) + r')\((\d+)\)'
    declaration = re.search(r'var abct=(.*?);', source)
    if not declaration:
        raise ValueError('Không tìm được cấu hình endpoint.')
    declaration = re.sub(calls, lambda m: json.dumps(decode(m[1])), declaration[1])
    config = {}
    for key, expression in zip(('process', 'captcha'), declaration.split(',abct2=')):
        parts = re.findall(r'"(?:[^"\\]|\\.)*"', expression)
        rest = re.sub(r'"(?:[^"\\]|\\.)*"', '', expression).replace('+', '').strip()
        if rest or not parts:
            raise ValueError('Endpoint expression không hỗ trợ.')
        config[key] = ''.join(json.loads(x) for x in parts)
    if set(config) != {'process', 'captcha'} or any(urlsplit(v).scheme != 'https' for v in config.values()):
        raise ValueError('Cấu hình endpoint không hợp lệ.')
    section = source[source.index('function info('):source.index('function setCo(')]
    section = re.sub(r'\b\w+\((\d+)\)', lambda m: json.dumps(decode(m[1])), section)
    literal = re.search(r'CCVGQ:((?:"(?:[^"\\]|\\.)*"\+?)+)', section)
    if not literal:
        raise ValueError('Không đọc được cấu hình info().')
    config['literal'] = ''.join(json.loads(x) for x in re.findall(r'"(?:[^"\\]|\\.)*"', literal[1]))
    return config


def image_from_base64(encoded):
    data = base64.b64decode(encoded.split(',')[-1], validate=True)
    if len(data) > 8*1024*1024:
        raise ValueError('Ảnh quá lớn.')
    image = Image.open(BytesIO(data)).convert('RGBA')
    white = Image.new('RGBA', image.size, 'white')
    white.alpha_composite(image)
    return ImageOps.autocontrast(ImageOps.grayscale(white.convert('RGB')))


def ocr(image, psm=7, digits=False):
    if not shutil.which('tesseract'):
        raise RuntimeError('Cài OCR: pkg install tesseract (Termux).')
    b = BytesIO()
    image.save(b, format='PNG')
    command = ['tesseract', 'stdin', 'stdout', '--psm', str(psm), '-l', 'eng']
    if digits:
        command += ['-c', 'tessedit_char_whitelist=0123456789.-']
    r = subprocess.run(command, input=b.getvalue(), capture_output=True, timeout=20)
    if r.returncode:
        raise RuntimeError(r.stderr.decode(errors='replace'))
    return r.stdout.decode().strip()


def calculate(text):
    text = text.replace('×','*').replace('x','*').replace('X','*').replace('÷','/').replace(':','/')
    text = text.replace('−','-').replace('–','-').replace('O','0').replace('o','0')
    text = re.sub(r'\s+', '', text).split('=')[0].strip('?')
    if not text or len(text)>50 or not re.fullmatch(r'[0-9+*/().-]+', text):
        raise ValueError('Không nhận dạng chắc chắn phép toán.')
    def walk(node):
        if isinstance(node, ast.Constant) and type(node.value) in (int,float):
            if abs(node.value)>1000000:
                raise ValueError('Operand quá lớn.')
            return Fraction(str(node.value))
        if isinstance(node, ast.UnaryOp) and isinstance(node.op,(ast.UAdd,ast.USub)):
            return -walk(node.operand) if isinstance(node.op,ast.USub) else walk(node.operand)
        if isinstance(node,ast.BinOp):
            a,b=walk(node.left),walk(node.right)
            if isinstance(node.op,ast.Add): return a+b
            if isinstance(node.op,ast.Sub): return a-b
            if isinstance(node.op,ast.Mult): return a*b
            if isinstance(node.op,ast.Div): return a/b
        raise ValueError('Phép toán không hỗ trợ.')
    return walk(ast.parse(text, mode='eval').body)


def read_math(encoded, expression=False):
    original=image_from_base64(encoded)
    bounds=ImageOps.invert(original).point(lambda x:255 if x>90 else 0).getbbox()
    cropped=original.crop(bounds) if bounds else original.copy()
    enlarged=cropped.resize((cropped.width*4,cropped.height*4))
    variants=[original,enlarged,enlarged.filter(ImageFilter.MedianFilter(3)),
              enlarged.point(lambda p:255 if p>160 else 0)]
    answers=[]
    for i,image in enumerate(variants):
        for psm in (7,13):
            text=ocr(ImageOps.expand(image,border=30,fill='white'),psm,not expression)
            if expression and not re.search(r'\d\s*[+xX×*/÷−-]\s*\d',text): continue
            if not expression and not re.fullmatch(r'-?\d+(?:\.\d+)?',text): continue
            try: answer=calculate(text)
            except (ValueError,SyntaxError,ZeroDivisionError): continue
            answers.extend([answer]*(4 if i==0 and psm==7 else 1))
    ranked=Counter(answers).most_common()
    if not ranked or (len(ranked)>1 and ranked[0][1]==ranked[1][1]):
        raise ValueError('OCR CAPTCHA không chắc chắn; không gửi đáp án đoán.')
    return ranked[0][0]


def solve_captcha(data):
    if not isinstance(data,dict) or not data.get('ok'):
        raise ValueError(f'CAPTCHA chưa sẵn sàng: {data}')
    if not data.get('token') or len(data.get('options',[]))!=6:
        raise ValueError('Response CAPTCHA thiếu token/options.')
    answer=read_math(data['imageBase64'],True)
    ids=[o['id'] for o in data['options'] if read_math(o['imageBase64'])==answer]
    if len(ids)!=1: raise ValueError('Không tìm được đúng một đáp án CAPTCHA.')
    return {'Token':data['token'],'SelectedIds':ids}


def wait(seconds):
    seconds=max(0,int(seconds))
    log(f'Chờ {seconds} giây...')
    time.sleep(seconds)


def widget_code(session,page,script,ua):
    import quickjs
    widget=urljoin(page.url,script)
    client_id=str(uuid.uuid4())
    version=re.search(r'Chrome/([\d.]+)',ua)
    profile={'screen':'1920 x 1080','browser':'Chrome','browserVersion':version[1] if version else '',
             'browserMajorVersion':version[1].split('.')[0] if version else '',
             'mobile':'false','os':'Windows','osVersion':'10','cookies':'true',
             'flashVersion':'no check','lang':'en-US','client_id':client_id}
    def initialize(href):
        source=get(session,widget,headers={'Referer':href}).text
        literals=[(name,ast.literal_eval(value)) for name,value in re.findall(
            r'var\s+(\w+)\s*=\s*([\"\x27](?:[^\"\x27\\]|\\.)*[\"\x27]);',source)]
        if len(literals)<4:raise ValueError('Widget không trả cấu hình hợp lệ.')
        key,code=literals[0][1],literals[1][1]
        sid=next((v for _,v in literals if re.fullmatch('[a-f0-9]{24}',v)),None)
        domain=literals[2][1]
        if not sid or not re.fullmatch(r'[a-z0-9.-]+',domain):
            raise ValueError('Thiếu session/domain widget.')
        delay1=re.search(r'var\s+traffic_wait_time\s*=\s*(\d+)',source)
        delay2=re.search(r'var\s+traffic_step_2_wait_time\s*=\s*(\d+)',source)
        if not delay1 or not delay2:raise ValueError('Không đọc được countdown widget.')
        p=urlsplit(href)
        profile.update(href=href,pathname=p.path or '/',hostname=p.hostname)
        headers={'Origin':f'{p.scheme}://{p.netloc}','Referer':href}
        api='https://'+domain+'/widget/'
        response=session.post(api+'client.js',data={'traffic_session':sid,'key':key,**profile},headers=headers)
        response.raise_for_status()
        context=quickjs.Context()
        context.set_memory_limit(64*1024*1024)
        context.set_time_limit(3)
        context.eval('''var window=globalThis;var location={href:"",hostname:""};
            var document={cookie:"",referrer:"https://google.com/",getElementById:function(){return {dataset:{},style:{}}}};
            var navigator={userAgent:"",language:"en-US",platform:"Win32"};
            var console={log:function(){}};var setTimeout=function(){};var setInterval=function(){};''')
        context.eval('var jscd='+json.dumps(profile)+';')
        context.eval(response.text)
        profile.update(json.loads(context.eval('JSON.stringify(jscd)')))
        return api,headers,{'traffic_session':sid,'key':key,'code':code},int(delay1[1]),int(delay2[1])
    api,headers,params,delay1,delay2=initialize(page.url)
    log('Widget nhiệm vụ: '+widget)
    wait(delay1)
    data=get(session,api+'get_quest_code.html',params={**params,**profile},headers=headers).json()
    if not isinstance(data,dict) or not data.get('success'):
        raise ValueError('Widget bước 1 bị từ chối: '+str(data))
    if data.get('id'):
        quest=data['id']
        links=re.findall(r'href=[\"\x27]([^\"\x27]+)[\"\x27]',page.text)
        article=next((urljoin(page.url,x) for x in links
                      if urlsplit(urljoin(page.url,x)).netloc==urlsplit(page.url).netloc
                      and urlsplit(urljoin(page.url,x)).path not in ('','/')
                      and not any(v in x.lower() for v in ('wp-','category','tag/','?','#','.css','.js',
                                                           'xmlrpc','feed','/author/','/login','/register','.xml','.php','.json'))),None)
        if not article:raise ValueError('Không tìm thấy bài viết bước hai của widget.')
        article_page=get(session,article,headers={'Referer':page.url})
        api,headers,params,_,delay2=initialize(article_page.url)
        wait(delay2)
        data=get(session,api+'get_quest_code.html',params={'id':quest,**params,**profile},headers=headers).json()
    if not isinstance(data,dict) or not data.get('success'):
        raise ValueError('Widget chưa cấp mã: '+str(data))
    code=re.sub(r'<[^>]*>','',str(data.get('html',''))).strip()
    if not re.fullmatch(r'[A-Za-z0-9]{4,16}',code):
        raise ValueError('Widget không trả mã hợp lệ: '+str(data))
    log('Mã nhiệm vụ widget: '+code)
    return code


def detect_widgets(urls):
    result=[]
    for url in urls:
        path=urlsplit(url).path
        if path.endswith('/traffic.js'):
            kind='traffic'
        elif re.search(r'/widget/service-v[23]\.js$',path):
            kind='meeapi'
        elif any(x in url.lower() for x in ('/traffic/','layma.net','direct-vite','website-embed','/widget/')):
            kind='unsupported'
        else:
            continue
        result.append({'provider':kind,'url':url})
    return result


def task_code(website, ua, provider='auto'):
    with requests.Session(impersonate='chrome',timeout=30) as session:
        session.headers['User-Agent']=ua
        page=get(session,website,headers={'Referer':'https://google.com/'})
        page_url=page.url
        parser=Scripts();parser.feed(page.text)
        detected=detect_widgets([urljoin(page_url,u) for u in parser.urls])
        log('Widget phát hiện: '+compact(detected))
        if provider=='auto':
            supported={item['provider'] for item in detected}
            provider='traffic' if 'traffic' in supported else 'meeapi' if 'meeapi' in supported else 'unsupported'
        if provider=='unsupported':
            raise ValueError('Website có loại widget chưa được hỗ trợ: '+compact(detected))
        if provider=='meeapi':
            widgets=[u for u in parser.urls if re.search(r'/widget/service-v[23]\.js$',urlsplit(u).path)]
            chosen=None
            for widget in widgets:
                source=get(session,urljoin(page_url,widget),headers={'Referer':page_url}).text
                refs=re.search(r'var\s+ref_domain_list\s*=\s*(\[[^;]*\])',source)
                if chosen is None:chosen=widget
                if refs and 'google.' in refs[1]:
                    chosen=widget
                    break
            if not chosen:raise ValueError('Website không có widget MeeAPI v2/v3.')
            return widget_code(session,page,chosen,ua)
        script=next((u for u in parser.urls if urlsplit(u).path.endswith('/traffic.js')),None)
        if not script: raise ValueError(f'{website} không tải traffic.js được hỗ trợ.')
        config=decode_config(get(session,urljoin(page_url,script)).text)
        parsed=urlsplit(page_url);origin=f'{parsed.scheme}://{parsed.netloc}'
        session.headers.update({'Origin':origin,'Referer':'https://google.com/'})
        rid=str(uuid.uuid4())
        def request(method,path,body=None,root=False,headers=None):
            h={'rid':rid,**(headers or {})}
            if body is not None: h['Content-Type']='application/json'
            r=session.request(method,urljoin(config['captcha' if root else 'process'],path),
                              headers=h,data=compact(body).encode() if body is not None else None)
            try: data=r.json()
            except ValueError: data=r.text
            return r,data
        ping,_=request('OPTIONS','ping')
        if ping.status_code >= 400:
            raise ValueError(f'API OPTIONS ping: HTTP {ping.status_code} tại {urlsplit(ping.url).hostname}.')
        h={k.lower():v for k,v in ping.headers.items()}
        log('Ping: '+compact({k:h.get(k) for k in ('cd','ms','icm','cp')}))
        date=datetime.fromtimestamp(int(h['time']))
        total=(date.second+date.minute)*date.hour
        value=total-date.day if int(h.get('icm','1'))>3 else total+date.day
        code=str(value-math.trunc(value/10)*10)
        wait(int(h['cd'])+3)
        if h.get('ms')=='1':
            r,_=request('OPTIONS','check-s-step');r.raise_for_status()
            links=re.findall(r'href=[\"\x27]([^\"\x27]+)[\"\x27]',page.text)
            article=next((urljoin(page_url,x) for x in links
                          if urlsplit(urljoin(page_url,x)).netloc==parsed.netloc
                          and urlsplit(urljoin(page_url,x)).path not in ('','/')
                          and not any(y in x for y in ('wp-','category','tag/','?','#','.css','.js'))),None)
            if not article: raise ValueError('Không tìm được bài viết cho bước hai.')
            page_url=get(session,article,headers={'Referer':page_url}).url
            wait(15)
        r,script=request('GET','browser-challenge.js?rid='+rid)
        r.raise_for_status()
        fields={}
        for key in ('challengeId','rid','token'):
            m=re.search(r'var\s+'+key+r"\s*=\s*'([^']*)'",script)
            if not m: raise ValueError('Máy chủ không cấp browser challenge hợp lệ.')
            fields[key]=m[1]
        buffer=BytesIO();Image.new('RGB',(200,40),'#ff6600').save(buffer,format='PNG')
        prefix=('data:image/png;base64,'+base64.b64encode(buffer.getvalue()).decode())[:64]
        raw='|'.join([ua,'en-US','Win32','1920x1080','1','webdriver-0','touch-0','visibility-visible',prefix])
        fields['domProof']=base64.b64encode(raw.encode()).decode()
        r,data=request('POST','browser-solve',fields)
        if r.status_code!=200 or not isinstance(data,dict) or not data.get('ok'):
            raise ValueError(f'Browser challenge bị từ chối: {data}')
        if h.get('cp')=='1':
            log('Đang đọc CAPTCHA toán...')
            r,data=request('GET','captcha-v3/math?'+urlencode({'rid':rid}),root=True)
            solution=solve_captcha(data);solution['Rid']=rid
            r,data=request('POST','captcha-v3/check',solution,root=True)
            if r.status_code!=200 or not isinstance(data,dict) or not data.get('ok'):
                raise ValueError(f'CAPTCHA bị từ chối: {data}')
        browser=re.search(r'Chrome/([\d.]+)',ua)
        os=re.search(r'Windows NT ([\d.]+)',ua)
        payload=dict(a_dmm=config['literal'],scrren='1920 × 1080',brower_name='Chrome',
                     brower_version=browser[1] if browser else 'Unknown',os_name='Windows',
                     os_version=os[1] if os else '',href=page_url,user_agent=ua,hostname=origin,
                     code=code,code_version=str((int(code)+4)*3-10))
        payload['user_agent']=payload['user_agent'][:-1]+h['icm']
        key_body=dict(payload)
        key_body['brower_version']=key_body['brower_version'][:-1]+h['icm']
        key=base64.b64encode(compact(key_body).encode()).decode()
        r,data=request('POST','create-code',payload,headers={'Content-Key':key})
        if r.status_code!=200 or not isinstance(data,dict) or not data.get('success') or not data.get('code'):
            raise ValueError(f'Không nhận được mã: {data}')
        log('Mã nhiệm vụ: '+data['code'])
        return data['code']


def keyword_candidates(keyword):
    direct=keyword.get('keyword_text','')
    if re.search(r'\b[a-z0-9-]+\.(?:com|net|org|io|vn|link|top)\b',direct,re.I):
        return [direct]
    image=image_from_base64(keyword['key_img'])
    readings=[]
    for psm in (7,6,11):
        text=ocr(image,psm).lower()
        text=''.join(c for c in unicodedata.normalize('NFD',text) if unicodedata.category(c)!='Mn')
        readings.append(text)
    log('Từ khóa OCR: '+Counter(readings).most_common(1)[0][0])
    return readings


def find_website(keyword,session):
    candidates=[]
    readings=keyword_candidates(keyword)
    search_queries=[readings[0]] if readings else []
    guide=keyword.get('img')
    if isinstance(guide,str) and guide.startswith('https://'):
        r=get(session,guide)
        if r.headers.get('content-type','').startswith('image/'):
            encoded=base64.b64encode(r.content).decode()
            guide_image=image_from_base64(encoded)
            readings += [ocr(guide_image,psm).lower() for psm in (6,11)]
            if guide_image.width<4000:
                enlarged=guide_image.resize((guide_image.width*2,guide_image.height*2))
                readings += [ocr(enlarged,psm).lower() for psm in (6,11)]
            for text in readings[3:]:
                lines=[line.strip() for line in text.splitlines() if len(line.strip())>20]
                title=next((line for line in lines if 'http' not in line and not re.search(r'\.[a-z]{2,5}\b',line)),None)
                if title and title not in search_queries:
                    search_queries.append(title)
    for text in readings:
        text=re.sub(r'(?<=[a-z0-9])\s*\.\s*(?=(?:com|net|org|io|vn|link|top|life|live|site|uk)\b)', '.', text)
        brand=re.sub(r'[^a-z0-9]','',readings[0]) if readings else ''
        for label,tld in re.findall(r'([a-z0-9-]+)\.(com|net|org|io|vn|link|top|life|live|site|uk)\b',text):
            for length in range(min(len(brand),len(label)),2,-1):
                if brand.endswith(label[:length]):
                    candidates.append('https://'+brand+label[length:]+'.'+tld+'/')
                    break
        if 'keoss.io' in text.replace(' ',''):
            candidates.append('https://keoss.io/')
        for domain in re.findall(r'\b(?:[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\.)+(?:[a-z]{2,24})\b',text):
            candidates.append('https://'+domain+'/')
        if re.fullmatch(r'[a-z0-9-]+',text.strip()):
            candidates.append('https://'+text.strip()+'.com/')
    if readings:
        try:
            search=get(session,'https://www.google.com/search',
                        params={'q':readings[0],'gbv':'1'},timeout=10)
            links=re.findall(r'href=[\"\x27]([^\"\x27]+)',search.text)
            for link in links:
                link=unescape(link)
                if link.startswith('/url?'):
                    from urllib.parse import parse_qs
                    query=parse_qs(urlsplit(link).query)
                    link=(query.get('q') or query.get('url') or [''])[0]
                p=urlsplit(link)
                if p.scheme=='https' and p.hostname and 'google' not in p.hostname:
                    candidates.append(f'https://{p.netloc}/')
        except (requests.exceptions.RequestException,ValueError):
            pass
    import xml.etree.ElementTree as ET
    from urllib.parse import parse_qs
    for query in search_queries[:2]:
        try:
            search=get(session,'https://www.bing.com/search',params={'q':query,'format':'rss'},timeout=10)
            root=ET.fromstring(search.text)
            links=[item.findtext('link','') for item in root.findall('.//item')]
            for link in links[:8]:
                p=urlsplit(link)
                if p.scheme=='https' and p.hostname:
                    candidates.append(f'https://{p.netloc}/')
        except (requests.exceptions.RequestException,ValueError,ET.ParseError):
            continue
    deadline=time.monotonic()+45
    for website in list(dict.fromkeys(candidates))[:16]:
        if time.monotonic()>=deadline:
            break
        try:
            page=get(session,website,headers={'Referer':'https://google.com/'},timeout=min(8,max(1,deadline-time.monotonic())))
            parser=Scripts();parser.feed(page.text)
            if any(urlsplit(u).path.endswith('/traffic.js') or re.search(r'/widget/service-v[23]\.js$',urlsplit(u).path) for u in parser.urls):
                return page.url
        except (requests.exceptions.RequestException,ValueError):
            continue
    raise ValueError('Không xác định chắc chắn website nhiệm vụ; chưa gửi mã nào.')


def run(url):
    if '://' not in url: url='https://'+url
    parsed=urlsplit(url)
    if parsed.scheme!='https' or parsed.hostname not in ('ontops.link','www.ontops.link'):
        raise ValueError('Nhập link HTTPS thuộc ontops.link.')
    link_id=parsed.path.strip('/')
    if not re.fullmatch(r'[A-Za-z0-9_-]+',link_id):
        raise ValueError('Link Ontop không hợp lệ.')
    url='https://ontops.link/'+link_id
    with requests.Session(impersonate='chrome',timeout=30) as session:
        log('Đang lấy nhiệm vụ và giữ session...')
        html=get(session,url).text
        match=re.search(r'<script[^>]*id="__NUXT_DATA__"[^>]*>(.*?)</script>',html,re.S)
        if not match: raise ValueError('Trang không có dữ liệu nhiệm vụ Nuxt.')
        entries=json.loads(match[1])
        data_map=next(v for v in entries if isinstance(v,dict) and 'get-data-'+link_id in v)
        task=entries[data_map['get-data-'+link_id]]
        if 'data_keyword' not in task:
            raise ValueError('Không có nhiệm vụ: '+str(task))
        keyword={k:entries[v] for k,v in entries[task['data_keyword']].items()}
        state=next(v for v in entries if isinstance(v,dict) and '$srid-'+link_id in v)
        visitor=next(v for v in entries if isinstance(v,dict) and 'user_agent' in v and 'x_country' in v)
        ua=entries[visitor['user_agent']]
        api_match=re.search(r'api_public:"([^"]+)"',html)
        if not api_match: raise ValueError('Không có cấu hình API Ontop.')
        api=api_match[1]
        if entries[task['is_en']]:
            raise ValueError('Nhiệm vụ tiếng Anh nhiều tầng CFM chưa được hỗ trợ.')
        for attempt in range(1,6):
            try:
                website=find_website(keyword,session)
                break
            except ValueError as error:
                if attempt==5:
                    raise ValueError('Đã thử 5 nhiệm vụ nhưng chưa tìm được website phù hợp.') from error
                log(f'Không tìm được website: {error}. Đang đổi nhiệm vụ ({attempt}/4)...')
                wait(3)
                changed_html=get(session,url,params={'o':'change','_':str(time.time_ns())},
                                 headers={'Referer':url,'User-Agent':ua,'Cache-Control':'no-cache'}).text
                changed_match=re.search(r'<script[^>]*id="__NUXT_DATA__"[^>]*>(.*?)</script>',changed_html,re.S)
                if not changed_match:
                    raise ValueError('Trang đổi nhiệm vụ không trả dữ liệu Nuxt.')
                entries=json.loads(changed_match[1])
                data_map=next(v for v in entries if isinstance(v,dict) and 'get-data-'+link_id in v)
                task=entries[data_map['get-data-'+link_id]]
                if not isinstance(task,dict) or 'data_keyword' not in task:
                    raise ValueError('Trang đổi nhiệm vụ không trả data_keyword.')
                if entries[task['is_en']]:
                    raise ValueError('Nhiệm vụ mới yêu cầu luồng tiếng Anh CFM chưa được hỗ trợ.')
                keyword={k:entries[v] for k,v in entries[task['data_keyword']].items()}
                state=next(v for v in entries if isinstance(v,dict) and '$srid-'+link_id in v)
                visitor=next(v for v in entries if isinstance(v,dict) and 'user_agent' in v and 'x_country' in v)
                ua=entries[visitor['user_agent']]
                changed_api=re.search(r'api_public:"([^"]+)"',changed_html)
                if changed_api:
                    api=changed_api[1]
        log('Website nhiệm vụ: '+website)
        code=task_code(website,ua)
        browser=re.search(r'Chrome/([\d.]+)',ua)
        os=re.search(r'Windows (.*)',ua)
        payload={'browser_name':'Chrome','browser_version':browser[1] if browser else '',
                 'os_name':'Windows','os_version':os[1] if os else '-','os_version_name':'5',
                 'keyword_answer':code,'link_shorten_id':link_id,'keyword':keyword['keyword_text'],
                  'ip':entries[visitor['IP']] or '','user_agent':ua,'device_name':'desktop',
                 'token':entries[task['too']],'keyword_id':keyword['id']}
        headers={'Origin':'https://ontops.link','Referer':url,
                 'rid':entries[state['$srid-'+link_id]],'ncl':'000000000','User-Agent':ua}
        for source,target in (('x_ip','x-nuxt-real-ip'),('x_country','x-nuxt-real-country'),
                              ('x_language','x-nuxt-real-language')):
            value=entries[visitor[source]] if source in visitor else None
            if value:
                headers[target]=str(value)
        response=session.post(urljoin(api,'process-link/get-final-link'),headers=headers,json=payload)
        try: data=response.json()
        except ValueError: raise ValueError(f'API trả HTTP {response.status_code}, không phải JSON.')
        log('JSON xác minh: '+compact(data))
        if (isinstance(data,dict) and not data.get('result') and
                'Object reference not set' in str(data.get('err',''))):
            site=get(session,website,headers={'Referer':'https://google.com/'})
            scripts=Scripts();scripts.feed(site.text)
            providers=detect_widgets([urljoin(site.url,u) for u in scripts.urls])
            log('Widget của phiên lỗi: '+compact(providers))
            if any(item['provider']=='meeapi' for item in providers):
                log('Có MeeAPI trên cùng website; thử xác minh mã widget đó với nguyên token nhiệm vụ.')
                alternative=task_code(website,ua,provider='meeapi')
                payload['keyword_answer']=alternative
                response=session.post(urljoin(api,'process-link/get-final-link'),headers=headers,json=payload)
                try:data=response.json()
                except ValueError:raise ValueError('Xác minh mã widget không trả JSON.')
                log('JSON xác minh widget: '+compact(data))
        if response.status_code!=200 or not data.get('result') or not data.get('data_link'):
            message=str(data.get('err') or '')
            if 'Object reference not set to an instance of an object' in message:
                raise ValueError('API Ontop get-final-link trả lỗi null-reference khi xác minh mã. '
                                 'Chưa nhận được link đích; không tự gửi lại mã hoặc đổi token của phiên này.')
            raise ValueError('Máy chủ chưa chấp nhận mã: '+message)
        destination=data['data_link'].get('url')
        if not destination: raise ValueError('Response không chứa link đích.')
        log('\nLink đích: '+destination)
        return destination


def resolve(url):
    visited=set()
    for step in range(1,21):
        if '://' not in url:
            url='https://'+url
        parsed=urlsplit(url)
        identity=(parsed.hostname or '').lower().removeprefix('www.')+parsed.path.rstrip('/')
        if identity in visited:
            raise ValueError('Phát hiện vòng lặp link Ontop: '+url)
        visited.add(identity)
        log(f'\nĐang xử lý link Ontop tầng {step}: {url}')
        destination=run(url)
        target=urlsplit(destination)
        if target.hostname not in ('ontops.link','www.ontops.link'):
            log('\nLink đích cuối cùng: '+destination)
            return destination
        url=destination
        log('Link đích vẫn là Ontop, tiếp tục xử lý...')
    raise ValueError('Đã đạt giới hạn 20 tầng Ontop; dừng để tránh lặp vô hạn.')


# ================= TELEGRAM BOT HANDLERS =================

@bot.message_handler(commands=['start', 'help'])
def send_welcome(message):
    user_id = message.from_user.id
    help_text = (
        "🤖 **Bot Vượt Link Ontop**\n\n"
        f"💰 Phí mỗi lần vượt link: **{COST_PER_USE} xu**\n\n"
        "📌 **Lệnh người dùng:**\n"
        "🔹 `/vuotlink <link>` : Vượt link Ontop (Trừ 100 xu)\n"
        "🔹 `/xemxu` : Kiểm tra số dư xu hiện tại\n"
        "🔹 `/nhapcode <code>` : Nạp mã giftcode nhận xu\n"
    )
    if message.from_user.id == ADMIN_ID:
        help_text += (
            "\n👑 **Lệnh Admin:**\n"
            "🔸 `/taocode <số_xu> <mã_code> <số_lần_dùng>` : Tạo giftcode dùng nhiều lần\n"
            "🔸 `/taocode_ngaunhien <số_xu> <số_lần_dùng>` : Tạo code ngẫu nhiên\n"
            "🔸 `/congxu <user_id> <số_xu>` : Cộng xu trực tiếp cho user\n"
            "🔸 `/thongbao <nội_dung>` : Gửi tin nhắn thông báo đến toàn bộ user\n"
        )
    bot.reply_to(message, help_text, parse_mode="Markdown")

@bot.message_handler(commands=['xemxu', 'me', 'balance'])
def check_balance(message):
    user_id = message.from_user.id
    balance = get_user_balance(user_id)
    bot.reply_to(message, f"💳 ID của bạn: `{user_id}`\n💰 Số dư hiện tại: **{balance} xu**", parse_mode="Markdown")

@bot.message_handler(commands=['nhapcode'])
def redeem_code(message):
    user_id = message.from_user.id
    args = message.text.split()
    if len(args) < 2:
        bot.reply_to(message, "❌ Vui lòng nhập cú pháp: `/nhapcode MÃ_CODE`", parse_mode="Markdown")
        return

    code_input = args[1].strip()
    conn = sqlite3.connect("database.db")
    cursor = conn.cursor()
    
    cursor.execute("SELECT amount, max_uses, used_count FROM giftcodes WHERE code = ?", (code_input,))
    row = cursor.fetchone()

    if not row:
        bot.reply_to(message, "❌ Mã Giftcode không tồn tại!")
        conn.close()
        return

    amount, max_uses, used_count = row[0], row[1], row[2]

    cursor.execute("SELECT 1 FROM code_usages WHERE code = ? AND user_id = ?", (code_input, user_id))
    already_used = cursor.fetchone()

    if already_used:
        bot.reply_to(message, "⚠️ Bạn đã sử dụng mã Giftcode này rồi, không thể dùng lại!")
        conn.close()
    elif used_count >= max_uses:
        bot.reply_to(message, "⚠️ Mã Giftcode này đã hết lượt sử dụng!")
        conn.close()
    else:
        cursor.execute("INSERT INTO code_usages (code, user_id) VALUES (?, ?)", (code_input, user_id))
        cursor.execute("UPDATE giftcodes SET used_count = used_count + 1 WHERE code = ?", (code_input,))
        conn.commit()
        conn.close()
        
        update_user_balance(user_id, amount)
        
        new_balance = get_user_balance(user_id)
        bot.reply_to(message, f"🎉 Nạp thành công **+{amount} xu**!\n👥 Lượt dùng: {used_count + 1}/{max_uses}\n💰 Số dư mới: **{new_balance} xu**", parse_mode="Markdown")


@bot.message_handler(commands=['taocode'])
def create_code(message):
    if message.from_user.id != ADMIN_ID:
        return
    args = message.text.split()
    if len(args) < 4:
        bot.reply_to(message, "❌ Cú pháp: `/taocode <số_xu> <mã_code> <số_lần_dùng>`\nVí dụ: `/taocode 100 CODEVIP 50`", parse_mode="Markdown")
        return

    try:
        amount = int(args[1])
        code = args[2].strip()
        max_uses = int(args[3])
        
        conn = sqlite3.connect("database.db")
        cursor = conn.cursor()
        cursor.execute("INSERT INTO giftcodes (code, amount, max_uses, used_count) VALUES (?, ?, ?, 0)", (code, amount, max_uses))
        conn.commit()
        conn.close()
        bot.reply_to(message, f"✅ Tạo thành công Code: `{code}`\n💰 Giá trị: **{amount} xu**/lượt\n👥 Giới hạn: **{max_uses} người dùng**", parse_mode="Markdown")
    except sqlite3.IntegrityError:
        bot.reply_to(message, "⚠️ Mã code này đã tồn tại trong hệ thống!")
    except ValueError:
        bot.reply_to(message, "❌ Số xu và số lần dùng phải là số nguyên!")

@bot.message_handler(commands=['taocode_ngaunhien'])
def create_random_code(message):
    if message.from_user.id != ADMIN_ID:
        return
    args = message.text.split()
    if len(args) < 3:
        bot.reply_to(message, "❌ Cú pháp: `/taocode_ngaunhien <số_xu> <số_lần_dùng>`\nVí dụ: `/taocode_ngaunhien 100 20`", parse_mode="Markdown")
        return

    try:
        amount = int(args[1])
        max_uses = int(args[2])
        code = ''.join(random.choices(string.ascii_uppercase + string.digits, k=8))
        
        conn = sqlite3.connect("database.db")
        cursor = conn.cursor()
        cursor.execute("INSERT INTO giftcodes (code, amount, max_uses, used_count) VALUES (?, ?, ?, 0)", (code, amount, max_uses))
        conn.commit()
        conn.close()
        bot.reply_to(message, f"🎲 Đã tạo code ngẫu nhiên: `{code}`\n💰 Giá trị: **{amount} xu**/lượt\n👥 Giới hạn: **{max_uses} người dùng**", parse_mode="Markdown")
    except ValueError:
        bot.reply_to(message, "❌ Số xu và số lần dùng phải là số nguyên!")

@bot.message_handler(commands=['congxu'])
def add_user_balance(message):
    if message.from_user.id != ADMIN_ID:
        return
    args = message.text.split()
    if len(args) < 3:
        bot.reply_to(message, "❌ Cú pháp: `/congxu <user_id> <số_xu>`", parse_mode="Markdown")
        return

    try:
        target_id = int(args[1])
        amount = int(args[2])
        update_user_balance(target_id, amount)
        new_bal = get_user_balance(target_id)
        bot.reply_to(message, f"✅ Đã cộng **{amount} xu** cho user `{target_id}`.\n💰 Số dư mới: **{new_bal} xu**", parse_mode="Markdown")
    except ValueError:
        bot.reply_to(message, "❌ User ID và Số xu phải là số nguyên!")

# ================= CHỨC NĂNG THÔNG BÁO TỪ ADMIN =================
@bot.message_handler(commands=['thongbao'])
def broadcast_message(message):
    if message.from_user.id != ADMIN_ID:
        return
    
    content = message.text.replace('/thongbao', '').strip()
    if not content:
        bot.reply_to(message, "❌ Cú pháp: `/thongbao <nội_dung_thông_báo>`", parse_mode="Markdown")
        return

    status_msg = bot.reply_to(message, "📢 Đang tiến hành sao chép và phát thông báo...", parse_mode="Markdown")

    announcement_text = content
    current_chat_id = message.chat.id
    group_success = False

    try:
        bot.send_message(current_chat_id, announcement_text, parse_mode="Markdown")
        group_success = True
    except Exception as e:
        print(f"Không gửi được vào nhóm hiện tại: {e}")

    conn = sqlite3.connect("database.db")
    cursor = conn.cursor()
    cursor.execute("SELECT user_id FROM users")
    users = cursor.fetchall()
    conn.close()

    success_count = 0
    fail_count = 0

    for (uid,) in users:
        if uid == current_chat_id:
            continue
        try:
            bot.send_message(uid, announcement_text, parse_mode="Markdown")
            success_count += 1
            time.sleep(0.1)
        except Exception as e:
            fail_count += 1

    report_result = (
        f"✅ **Đã phát thông báo thành công!**\n"
        f"- Gửi vào nhóm/box: {'Thành công ✅' if group_success else 'Thất bại ❌'}\n"
        f"- Gửi inbox cá nhân: `{success_count}` người nhận"
    )
    
    try:
        bot.edit_message_text(
            chat_id=current_chat_id,
            message_id=status_msg.message_id,
            text=report_result,
            parse_mode="Markdown"
        )
    except Exception:
        bot.send_message(current_chat_id, report_result, parse_mode="Markdown")


@bot.message_handler(commands=['vuotlink'])
def process_link_command(message):
    user_id = message.from_user.id
    text_content = message.text.replace('/vuotlink', '').strip()
    if not text_content:
        bot.reply_to(message, "❌ Vui lòng nhập cú pháp: `/vuotlink <link_1> <link_2> ...` (hoặc dán nhiều link)", parse_mode="Markdown")
        return

    urls = [u.strip() for u in text_content.split() if u.strip()]
    if not urls:
        bot.reply_to(message, "❌ Không tìm thấy link hợp lệ nào!", parse_mode="Markdown")
        return

    total_cost = len(urls) * COST_PER_USE
    balance = get_user_balance(user_id)

    if balance < total_cost:
        bot.reply_to(message, f"⚠️ Số dư không đủ! Bạn cần tổng cộng **{total_cost} xu** cho {len(urls)} link (Mỗi link {COST_PER_USE} xu).\n💰 Số dư hiện tại: **{balance} xu**\n👉 Dùng `/nhapcode <code>` để nạp thêm.", parse_mode="Markdown")
        return

    status_msg = bot.reply_to(message, f"🔄 Đang xử lý **{len(urls)} link**... Vui lòng đợi trong giây lát...", parse_mode="Markdown")

    success_results = []
    fail_results = []
    processed_count = 0

    for idx, url in enumerate(urls, 1):
        try:
            destination = resolve(url)
            update_user_balance(user_id, -COST_PER_USE)
            processed_count += 1
            success_results.append(f"{idx}. `{url}`\n   ➡️ `{destination}`")
        except Exception as e:
            fail_results.append(f"{idx}. `{url}`\n   ❌ Lỗi: {str(e)}")

    new_bal = get_user_balance(user_id)

    report = f"📊 **KẾT QUẢ VƯỢT LINK ({processed_count}/{len(urls)} thành công):**\n\n"
    if success_results:
        report += "✅ **Thành công:**\n" + "\n".join(success_results) + "\n\n"
    if fail_results:
        report += "❌ **Thất bại:**\n" + "\n".join(fail_results) + "\n\n"
    
    report += f"💸 Đã trừ tổng cộng: **{processed_count * COST_PER_USE} xu**\n💰 Số dư còn lại: **{new_bal} xu**"

    try:
        bot.edit_message_text(
            chat_id=message.chat.id,
            message_id=status_msg.message_id,
            text=report,
            disable_web_page_preview=True,
            parse_mode="Markdown"
        )
    except Exception:
        bot.send_message(message.chat.id, report, disable_web_page_preview=True)

if __name__ == '__main__':
    print("Telegram Bot đang chạy...")
    bot.infinity_polling()
