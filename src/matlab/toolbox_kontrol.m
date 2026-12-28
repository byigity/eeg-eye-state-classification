function toolbox_kontrol(R,veri,klasor)
% TOOLBOX_KONTROL  Varsa kurulu MATLAB toolbox'larıyla ikinci hesap.
% Çekirdek sonuçlar değiştirilmez. CSV'ler eğitime girdi olmaz.
% Ek testler başarısız olursa durum raporlanır, ana grafikler yine üretilir.
fid = fopen(fullfile(klasor,'toolbox.txt'),'wt','n','UTF-8');
if fid<0
    warning('toolbox.txt yazılamadı. Ek doğrulama yapılmadı.');
    return
end
kapat = onCleanup(@() fclose(fid)); %#ok<NASGU>
fprintf(fid,'MATLAB %s (%s)\n',version,version('-release'));
fprintf(fid,'Bağımsız değişkenler yalnızca EEG kayıtlarından çıkarıldı. 1 = göz kapalı.\n');
X = R.X; Z = R.testX; sg = false; stats = false;
try
    [A,B] = filtrele(veri);
    [x,pa] = oranlar(A,4); [z,~] = oranlar(B,4);
    ana = abs(x-R.X(:,8:16)); ek = abs(z-R.testX(:,8:16));
    maxFark = max([ana(:);ek(:)]);
    fprintf(fid,'Signal Processing Toolbox / fir1, hamming, hann, periodogram\n');
    fprintf(fid,'1120 pencere, 9 oran. En büyük mutlak oran farkı %.12g\n',maxFark);
    fprintf(fid,'İlk Oz penceresi. Alfa %.6f, toplam %.6f µV², pay %.6f%%\n',pa(1),pa(2),100*pa(1)/pa(2));
    assert(isfinite(maxFark) && maxFark<1e-8,'Bant oranı farkı toleransın dışında.');
    X(:,8:16)=x; Z(:,8:16)=z; X(:,7)=mean(x(:,4:6),2);
    sg=true; fprintf(fid,'Sinyal hesabı tolerans içinde.\n');
catch hata
    fprintf(fid,'Signal Processing Toolbox doğrulanamadı. %s\n',hata.message);
    fprintf(fid,'Sınıflandırma kontrolü için temel MATLAB öznitelikleri kullanılacak.\n');
    warning('Sinyal kontrolü tamamlanamadı. %s',hata.message);
end
try
    g={7,1:6,8:16,[1:6 8:16],11:13};
    P=zeros(numel(R.Y),6);
    for j=1:5
        P(:,j)=loso(X(:,g{j}),R.Y,R.kisi);
    end
    P(:,6)=sinifla(X(:,8:16),R.Y,Z(:,8:16));
    fark=sum(P~=[R.tahmin R.testTahmin],1);
    fprintf(fid,'Statistics and Machine Learning Toolbox / fitcknn, predict, confusionmat\n');
    fprintf(fid,'Sıra = alfa ortalaması, zaman, bant, birleşik, üç alfa, yeni grup\n');
    fprintf(fid,'Temel MATLAB ile 3360 karardaki farklar    %d %d %d %d %d %d\n',fark);
    C=confusionmat(R.Y,P(:,3),'Order',[0 1]);
    C2=confusionmat(R.testY,P(:,6),'Order',[0 1]);
    fprintf(fid,'LOSO matrisi [TN FP / FN TP]   %d %d / %d %d\n',C.');
    fprintf(fid,'Yeni grup matrisi              %d %d / %d %d\n',C2.');
    T=array2table([R.kisi R.Y P(:,1:5) R.testKisi R.testY P(:,6)], ...
        'VariableNames',{'Kisi','Gercek','Alfa','Zaman','Bant','Birlesik','Alfa3','YeniKisi','YeniGercek','YeniTahmin'});
    writetable(T,fullfile(klasor,'toolbox_tahminler.csv'));
    assert(all(fark==0) && isequal(C,R.C) && isequal(C2,R.C2),'Tahmin farkı var. Ayrıntılar için iki tabloyu karşılaştırın.');
    stats=true; fprintf(fid,'Sınıflandırma sonuçları eşleşti.\n');
catch hata
    fprintf(fid,'Statistics and Machine Learning Toolbox doğrulanamadı. %s\n',hata.message);
    warning('Sınıflandırma kontrolü tamamlanamadı. %s',hata.message);
end
if sg && stats
    try
        sure=[1;2;4;8;28;56];
        sonuc=zeros(numel(sure),4);
        for j=1:numel(sure)
            sn=sure(j); U=oranlar(A,sn);
            y=repelem(mod((0:39)',2),56/sn);
            kisi=repelem((1:20)',112/sn);
            pp=loso(U,y,kisi);
            if sn==4, assert(isequal(pp,R.tahmin(:,3))); end
            sonuc(j,:)=[sn numel(y) nnz(pp==y) 100*mean(pp==y)];
        end
        writetable(array2table(sonuc,'VariableNames',{'Saniye','Pencere','Dogru','DogrulukYuzde'}), ...
            fullfile(klasor,'toolbox_sureler.csv'));
        fprintf(fid,'Saniye / toplam / doğru / yüzde\n');
        fprintf(fid,'%d  %d  %d  %.5f\n',sonuc.');
        fprintf('Toolbox ile sinyal, sınıflandırma ve süre kontrolleri tamamlandı.\n');
    catch hata
        fprintf(fid,'Ek süre deneyi tamamlanamadı. %s\n',hata.message);
        warning('Süre deneyi tamamlanamadı. %s',hata.message);
    end
else
    fprintf(fid,'Süre deneyi için iki toolbox kontrolü de başarılı olmalıdır. Bu deney atlandı.\n');
end
fprintf('Toolbox kontrol ayrıntıları  %s\n',fullfile(klasor,'toolbox.txt'));
end

function [A,B] = filtrele(veri)
fs=160;
h=fir1(320,[2 30]/(fs/2),'bandpass',hamming(321,'symmetric'),'noscale');
h=h(:); h=h/sum(h.*cos(2*pi*10*(-160:160)'/fs));
ilk=load(fullfile(veri,'EEG.mat'),'eeg');
yeni=load(fullfile(veri,'test.mat'),'eeg');
% 60 s boyunca her kanal ve kayıt ayrı sütundur. Kayıt sınırları karışmaz.
A=conv2(reshape(double(ilk.eeg),9600,120),h,'same');
B=conv2(reshape(double(yeni.eeg),9600,120),h,'same');
end

function [X,ornek] = oranlar(C,sn)
fs=160; n=sn*fs; m=56/sn;
% Önce her kanalın zaman dilimleri, sonra kanallar ve kayıtlar sıralı.
a=reshape(C(321:end-320,:),n,[]);
a=a-mean(a,1);
[P,f]=periodogram(a,hann(n,'symmetric'),n,fs,'onesided');
guc=@(lo,hi) sum(P(f>=lo & f<hi,:),1)*(fs/n);
top=guc(4,30); alfa=guc(8,13);
assert(all(top>0),'Bant gücü sıfır.');
kanal=@(r) reshape(permute(reshape(r,[m,3,40]),[1 3 2]),[],3);
X=[kanal(guc(4,8)./top) kanal(alfa./top) kanal(guc(13,30)./top)];
ornek=[alfa(m+1) top(m+1)]; % ilk kaydın ikinci kanalı (Oz), ilk pencere
end

function P=loso(X,Y,kisi)
P=zeros(size(Y));
for k=1:20
    test=kisi==k;
    assert(~any(ismember(kisi(test),kisi(~test))));
    P(test)=sinifla(X(~test,:),Y(~test),X(test,:));
end
end

function P=sinifla(X,Y,Z)
M=fitcknn(X,Y,'NumNeighbors',5,'NSMethod','exhaustive','Distance','euclidean', ...
    'DistanceWeight','equal','Standardize',true,'IncludeTies',false);
P=predict(M,Z);
end
