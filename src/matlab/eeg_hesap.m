function R = eeg_hesap(veri)
% EEG_HESAP  Ana projenin sinyal işleme ve 5-NN işlemlerini tekrarlar.
% Kök girdi yalnızca iki MAT dosyasıdır. CSV kontrolleri bu fonksiyondan sonra yapılır.
% Ana dört gruba ek olarak kanal başına alfa ve S021–S040 sınaması döner.
    A = ozellikler(fullfile(veri,'EEG.mat'));
    B = ozellikler(fullfile(veri,'test.mat'));
    X = A.X; Y = A.Y; kisi = A.kisi;
    % V1'in dört öznitelik kümesi aynen korunur. Beşinci küme ek analiz.
    gruplar = {7,1:6,8:16,[1:6 8:16],11:13};
    pred = zeros(numel(Y),numel(gruplar));
    for j = 1:numel(gruplar)
        pred(:,j) = kisiDisiKNN(X(:,gruplar{j}),Y,kisi,5);
    end
    % İkinci gruptan ölçek veya model ayarı öğrenilmez.
    P2 = sabitModel(X(:,8:16),Y,B.X(:,8:16),5);
    R = A;
    R.tahmin = pred;
    R.testKisi = B.kisi+20;
    R.testX = B.X;
    R.testY = B.Y;
    R.testTahmin = P2;
    R.C = accumarray([Y+1 pred(:,3)+1],1,[2 2]);
    R.C2 = accumarray([B.Y+1 P2+1],1,[2 2]);
    R.dogru = [sum(pred==Y,1) sum(P2==B.Y)];
    R.oran = 100 * R.dogru / numel(Y);
    R.kisiDogru = zeros(20,5);
    R.sinifDogru = zeros(20,2);
    R.kisiAlfa = zeros(20,2);
    R.yeniDogru = zeros(20,1);
    for s = 1:20
        mask = kisi==s;
        assert(nnz(mask)==28 && nnz(mask & Y==1)==14,'Kişi veya etiket sayısı hatalı.');
        R.kisiDogru(s,:) = sum(pred(mask,:)==Y(mask),1);
        for etiket = 0:1
            m = mask & (Y==etiket);
            R.sinifDogru(s,etiket+1) = sum(pred(m,3)==etiket);
            R.kisiAlfa(s,etiket+1) = 100*mean(X(m,7));
        end
        m = B.kisi==s;
        R.yeniDogru(s) = sum(B.Y(m)==P2(m));
    end
    assert(isequal(sum(R.kisiDogru,1),R.dogru(1:5)));
    assert(sum(R.yeniDogru)==R.dogru(6));
    assert(isequal(sum(R.sinifDogru,2),R.kisiDogru(:,3)));
    assert(all(abs(sum(reshape(X(:,8:16),560,3,3),3)-1)<1e-8,'all'));
end

function A = ozellikler(file)
D = load(file,'fs','eeg');
fs = D.fs;
assert(fs==160 && isequal(size(D.eeg),[9600 3 40]),'Beklenmeyen veri boyutu');
% Hamming pencereli 320. derece FIR. 10 Hz kazancını 1 yap.
n = (-160:160)';
h = (sin(2*pi*30*n/fs)-sin(2*pi*2*n/fs))./(pi*n);
h(n==0) = 2*(30-2)/fs; % merkezde analitik limit
h = h.*(0.54+0.46*cos(pi*n/160));
h = h/sum(h.*cos(2*pi*10*n/fs));
N = 4*fs; % dört saniye, 0.25 Hz frekans adımı
w = 0.5-0.5*cos(2*pi*(0:N-1)'/(N-1)); % Hann penceresi
f = (0:N/2)'*fs/N;
X = zeros(560,16); Y = zeros(560,1); kisi = Y;
spektrum = zeros(N/2+1,560);
for r=1:40
    ham = double(D.eeg(:,:,r)); % sütunlar O1, Oz, O2 (mikrovolt)
    temiz = conv2(ham,h,'same'); % simetrik, çevrimdışı merkezlenmiş filtre
    if r==1
        ornek = [ham(:,2),temiz(:,2)];
    elseif r==2
        ornek(:,3) = temiz(:,2); % yalnızca örnek çizimi için
    end
    % İki uçtan 2 s at. 56 saniyeyi örtüşmesiz 14 parçaya ayır.
    for j=1:14
        i = 14*(r-1)+j;
        a = temiz(2*fs+(j-1)*N+(1:N),:);
        a = a-mean(a,1);
        P = abs(fft(a.*w,[],1)).^2/(fs*sum(w.^2));
        P = P(1:N/2+1,:); P(2:end-1,:) = 2*P(2:end-1,:);
        spektrum(:,i) = mean(P,2);
        guc = @(lo,hi) sum(P(f>=lo & f<hi,:),1)*(fs/N);
        toplam = guc(4,30);
        assert(all(toplam>0),'Sıfır bant gücü');
        teta = guc(4,8)./toplam;
        alfa = guc(8,13)./toplam;
        beta = guc(13,30)./toplam;
        rmsDegeri = sqrt(mean(a.^2,1));
        fark = mean(abs(diff(a,1,1)),1);
        X(i,:) = [rmsDegeri fark mean(alfa) teta alfa beta];
        kisi(i) = ceil(r/2);
        Y(i) = mod(r-1,2); % R01 açık, R02 kapalı
    end
end
assert(all(isfinite(X(:))) && sum(Y)==280);
A.X = X; A.Y = Y; A.kisi = kisi;
A.fs = fs; A.f = f; A.ornek = ornek; A.spektrum = spektrum;
end

function pred = kisiDisiKNN(X,Y,kisi,k)
% Bir kişinin tüm pencereleri testte, kalan 19 kişi eğitimde.
pred = zeros(size(Y));
for s=1:20
    test = kisi==s;
    A = X(~test,:); etiket = Y(~test);
    mu = mean(A,1); sd = std(A,0,1); sd(sd==0)=1;
    A = (A-mu)./sd;
    for i=find(test)'
        b = (X(i,:)-mu)./sd;
        d2 = sum((A-b).^2,2);
        [~,idx] = sort(d2);
        pred(i) = sum(etiket(idx(1:k)))>k/2;
    end
end
end

function pred = sabitModel(A,etiket,B,k)
% Modelin eğitim grubu ilk 20 kişi, test grubu sonraki 20 kişidir.
mu = mean(A,1); sd = std(A,0,1); sd(sd==0) = 1;
A = (A-mu)./sd;
B = (B-mu)./sd;
pred = zeros(size(B,1),1);
for i = 1:size(B,1)
    d2 = sum((A-B(i,:)).^2,2);
    [~,idx] = sort(d2);
    pred(i) = sum(etiket(idx(1:k)))>k/2;
end
end
