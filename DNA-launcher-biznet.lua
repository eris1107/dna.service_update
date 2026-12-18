-- D.N.A Biznet bootstrap prototype 0.2. No embedded customer token/password.
-- Run only in an authorized test environment. Compatibility is not verified here.
local BASE = "https://dna-panda.duckdns.org"
local Players=game:GetService('Players')
local Http=game:GetService('HttpService')
local me=Players.LocalPlayer
local net=type(request)=='function' and request or type(http_request)=='function' and http_request or type(syn)=='table' and syn.request
if type(net)~='function' then warn('[DNA] HTTP tidak tersedia.');return end
if type(loadstring)~='function' then warn('[DNA] Pemuat skrip tidak tersedia.');return end
if me.PlayerGui:FindFirstChild('DNAAccountLogin')then warn('[DNA] Panel login sudah terbuka.');return end
local gui=Instance.new('ScreenGui');gui.Name='DNAAccountLogin';gui.ResetOnSpawn=false;gui.Parent=me:WaitForChild('PlayerGui')
local panel=Instance.new('Frame');panel.Size=UDim2.fromOffset(410,360);panel.Position=UDim2.new(.5,-205,.5,-180);panel.BackgroundColor3=Color3.fromRGB(16,29,47);panel.Parent=gui
Instance.new('UICorner',panel).CornerRadius=UDim.new(0,14)
local title=Instance.new('TextLabel');title.Text='D.N.A · Login Logger Biznet';title.Size=UDim2.new(1,-40,0,45);title.BackgroundTransparency=1;title.TextSize=18;title.TextColor3=Color3.new(1,1,1);title.Parent=panel
local function field(label,y,secret)
 local box=Instance.new('TextBox');box.PlaceholderText=label;box.Text='';box.ClearTextOnFocus=false;box.Size=UDim2.fromOffset(370,36);box.Position=UDim2.fromOffset(20,y);box.TextSize=14;box.BackgroundColor3=Color3.fromRGB(28,46,66);box.TextColor3=Color3.new(1,1,1);box.Parent=panel
 if secret then
  -- Password rendering is not masked by native TextBox. Cover when not focused.
  local cover=Instance.new('TextLabel');cover.Size=UDim2.fromScale(1,1);cover.BackgroundColor3=box.BackgroundColor3;cover.TextColor3=box.TextColor3;cover.Text='Password (klik untuk isi)';cover.TextSize=14;cover.Parent=box
  cover.Active=true
  cover.InputBegan:Connect(function(input)if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then cover.Visible=false;box:CaptureFocus()end end)
  box.Focused:Connect(function()cover.Visible=false end)
  box.FocusLost:Connect(function()cover.Text=#box.Text>0 and string.rep('•',math.min(#box.Text,20))or'Password (klik untuk isi)';cover.Visible=true end)
 end
 return box
end
local email=field('Email',55,false)
local password=field('Password pelanggan (12–200 karakter)',100,true)
local code=field('Kode aktivasi, hanya jika belum aktif',145,false)
local status=Instance.new('TextLabel');status.Size=UDim2.fromOffset(370,76);status.Position=UDim2.fromOffset(20,265);status.TextWrapped=true;status.TextSize=12;status.BackgroundTransparency=1;status.TextColor3=Color3.fromRGB(198,227,234);status.Text='Register sekali. Akun dengan kode aktif cukup Login. Jangan rekam layar saat mengisi password.';status.Parent=panel
local busy=false;local accountToken=nil
local function api(path,body,token)
 local headers={['Content-Type']='application/json'};if token then headers.Authorization='Bearer '..token end
 local ok,response=pcall(net,{Url=BASE..path,Method='POST',Headers=headers,Body=Http:JSONEncode(body or {})})
 if not ok or type(response)~='table'then return nil,'Jaringan gagal'end
 local parsed,data=pcall(function()return Http:JSONDecode(response.Body)end)
 if not parsed or type(data)~='table'then return nil,'Respons server tidak dapat dibaca'end
 if tonumber(response.StatusCode)<200 or tonumber(response.StatusCode)>=300 then return nil,tostring(data.error or 'Permintaan ditolak')end
 return data
end
local function startMain(token)
 local data,problem=api('/api/logger-source',{},token);if not data then status.Text=problem;return end
 if type(data.source)~='string'then status.Text='Skrip utama kosong';return end
 local fn,compileError=loadstring(data.source)
 if not fn then status.Text='Skrip utama belum bisa dimuat. Hubungi pengelola.';return end
 _G.DNA_BOOTSTRAP_AUTH={token=token,baseUrl=BASE,version=data.version,accountId=data.accountId}
 password.Text='';email.Text='';code.Text=''
 local ok=pcall(fn)
 _G.DNA_BOOTSTRAP_AUTH=nil
 if ok then gui:Destroy()else status.Text='Skrip utama gagal berjalan. Hubungi pengelola; jangan membagikan token.'end
end
local function button(label,x,y,width,callback)
 local b=Instance.new('TextButton');b.Text=label;b.Size=UDim2.fromOffset(width,32);b.Position=UDim2.fromOffset(x,y);b.BackgroundColor3=Color3.fromRGB(99,215,190);b.TextColor3=Color3.fromRGB(13,34,43);b.Parent=panel
 b.Activated:Connect(function()if busy then return end;busy=true;task.spawn(function()local ok=pcall(callback);if not ok then status.Text='Terjadi kesalahan. Periksa koneksi atau hubungi pengelola.'end;busy=false end)end)
 return b
end
button('Register',20,195,115,function()
 local data,problem=api('/api/logger/register',{email=email.Text,password=password.Text})
 status.Text=data and 'Pendaftaran berhasil. Sekarang Login.'or problem
end)
button('Login',145,195,115,function()
 local data,problem=api('/api/logger/login',{email=email.Text,password=password.Text})
 if not data then status.Text=problem;return end
 accountToken=data.accountToken
 if data.needsVoucher then status.Text='Login berhasil. Masukkan kode lalu klik Aktifkan kode.'else startMain(data.token)end
end)
button('Aktifkan kode',20,235,240,function()
 if not accountToken then status.Text='Login dahulu.';return end
 local data,problem=api('/api/logger/voucher',{code=code.Text},accountToken)
 if not data then status.Text=problem;return end
 startMain(data.token)
end)
button('Tutup',275,195,115,function()password.Text='';accountToken=nil;gui:Destroy()end)
