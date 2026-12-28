function eeg_sunum()
% EEG_SUNUM  8 ayrı MATLAB grafiği, sonuç tabloları ve doğrulama kaydı.
% Paketi ayrı bir klasöre çıkarıp komut penceresinde eeg_sunum yazın.
% Önce gerçek EEG verisi işlenir. Referans CSV'ler yalnızca son kontrolde okunur.
root = fileparts(mfilename('fullpath'));
veri = fullfile(root,'veri');
assert(isfile(fullfile(veri,'EEG.mat')) && isfile(fullfile(veri,'test.mat')), ...
    'Run scripts/prepare_data.py or place both prepared MAT files in src/matlab/veri.');
fprintf('EEG kayıtları işleniyor. İlk 20 kişi ve yeni 20 kişi ayrı değerlendiriliyor.\n');
R = eeg_hesap(veri);
% Optional comparison against previously generated independent predictions.
refs = {'kontrol.csv','alfa3.csv','yeni20.csv'};
present = cellfun(@(name) isfile(fullfile(veri,name)),refs);
if all(present)
    % Her satırdaki kimliği, gerçek etiketi ve tahmini doğrula.
    a = readmatrix(fullfile(veri,'kontrol.csv'),'NumHeaderLines',1);
    b = readmatrix(fullfile(veri,'alfa3.csv'),'NumHeaderLines',1);
    d = readmatrix(fullfile(veri,'yeni20.csv'),'NumHeaderLines',1);
    assert(isequal(size(a),[560 6]) && isequal(size(b),[560 3]) && isequal(size(d),[560 3]), ...
        'Referans tablosu boyutunu kontrol edin.');
    assert(isequal(a(:,1:2),[R.kisi R.Y]) && isequal(b(:,1:2),[R.kisi R.Y]) && ...
        isequal(d(:,1:2),[R.testKisi R.testY]),'Kişi veya etiket sırası uyuşmuyor.');
    fark = sum([R.tahmin R.testTahmin]~=[a(:,3:6) b(:,3) d(:,3)],1);
    fprintf('Ana deney farkları    %d %d %d %d\n',fark(1:4));
    fprintf('Ek deney farkları     %d %d\n',fark(5:6));
    if any(fark)
        warning('Bazı tahminler referanstan farklı. Kontrollü sonuç olarak sunmadan önce farkları inceleyin.');
    end
elseif any(present)
    error('Provide all three optional reference CSVs or remove them all.');
else
    fark = nan(1,6);
    fprintf('Reference CSVs not supplied; independent reference check skipped. Toolbox verification still runs.\n');
end
% Önceki çalışmaları korumak için her çalışmada yeni bir klasör aç.
ad = ['EEG_Ciktilar_' char(datetime('now','Format','yyyyMMdd_HHmmss_SSS'))];
klasor = fullfile(root,ad);
assert(~isfolder(klasor) && ~isfile([klasor '.zip']),'Çıktı adı kullanımda. Tekrar çalıştırın.');
[ok,msg] = mkdir(klasor);
if ~ok, error('Yeni çıktı klasörü açılamadı. %s',msg); end
fprintf('Çıktı klasörü  %s\n',klasor);
tablolariKaydet(R,fark,klasor);
toolbox_kontrol(R,veri,klasor);
isim = {'01_iki_durum','02_ham_ve_FIR','03_guc_spektrumu','04_dort_grup', ...
    '05_hata_matrisi','06_kisi_bazinda','07_uc_alfa_ve_dokuz_bant','08_yeni_katilimcilar'};
for j = 1:numel(isim)
    fprintf('Grafik %d/%d  %s\n',j,numel(isim),isim{j});
    dosya = fullfile(klasor,[isim{j} '.png']);
    grafikKaydet(j,R,dosya);
    bilgi = imfinfo(dosya);
    fprintf('    %d x %d piksel\n',bilgi.Width,bilgi.Height);
end
% Ham EEG, kaynak kodu ve klasörün dışındaki dosyalar çıktı arşivine girmez.
dosyalar = dir(klasor);
dosyalar = dosyalar(~[dosyalar.isdir]);
assert(nnz(endsWith({dosyalar.name},'.png'))==8,'PNG sayısı sekiz olmalı.');
arsiv = [klasor '.zip'];
zip(arsiv,{dosyalar.name},klasor);
fprintf('\nBitti. Paylaşılacak çıktı arşivi\n%s\n',arsiv);
if all(isnan(fark))
    fprintf('Reference CSV comparison skipped; see toolbox.txt for numerical cross-checks.\n');
elseif ~any(fark)
    fprintf('Tüm tahminler referansla eşleşti. Bu, tüm tahminlerin doğru olduğu anlamına gelmez.\n');
else
    fprintf('DİKKAT. Önce kontrol.txt içindeki farkları inceleyin.\n');
end
end

function tablolariKaydet(R,fark,klasor)
ad = ["Alfa ortalaması";"Zaman";"Bant";"Birleşik";"Ek - Kanal başına alfa";"Ek - Yeni 20 kişi"];
sayim = zeros(6,4);
for g = 1:6
    if g==6
        y = R.testY; p = R.testTahmin;
    else
        y = R.Y; p = R.tahmin(:,g);
    end
    C = accumarray([y+1 p+1],1,[2 2]);
    sayim(g,:) = [C(1,:) C(2,:)];
end
tn = sayim(:,1); fp = sayim(:,2); fn = sayim(:,3); tp = sayim(:,4);
T = table(ad,(tn+tp),R.oran',100*tp./(tp+fn),100*tn./(tn+fp), ...
    200*tp./(2*tp+fp+fn),tn,fp,fn,tp,fark', ...
    'VariableNames',{'Grup','Dogru','DogrulukYuzde','DuyarlilikYuzde', ...
    'OzgullukYuzde','F1Yuzde','TN','FP','FN','TP','ReferansFarki'});
disp(T);
writetable(T,fullfile(klasor,'sonuclar.csv'),'Encoding','UTF-8');
v = [R.kisi R.Y R.tahmin];
writetable(array2table(v,'VariableNames',{'Kisi','Gercek','Alfa','Zaman','Bant','Birlesik','Alfa3'}), ...
    fullfile(klasor,'tahminler.csv'));
writetable(array2table([R.testKisi R.testY R.testTahmin],'VariableNames',{'Kisi','Gercek','Bant'}), ...
    fullfile(klasor,'yeni20_tahminler.csv'));
K = array2table([(1:20)' R.kisiAlfa R.sinifDogru R.kisiDogru(:,[5 3])], ...
    'VariableNames',{'Kisi','AcikAlfaYuzde','KapaliAlfaYuzde','AcikDogru14', ...
    'KapaliDogru14','Alfa3Dogru28','BantDogru28'});
writetable(K,fullfile(klasor,'kisiler.csv'));
fid = fopen(fullfile(klasor,'kontrol.txt'),'wt','n','UTF-8');
assert(fid>=0,'Kontrol metni açılamadı.');
kapat = onCleanup(@() fclose(fid)); %#ok<NASGU>
fprintf(fid,'MATLAB %s  (%s)\n',version,version('-release'));
if all(isnan(fark))
    fprintf(fid,'Independent reference CSV comparison skipped (not supplied).\n');
else
    fprintf(fid,'Ana dört grupta referans tahminlerinden fark   %d %d %d %d\n',fark(1:4));
    fprintf(fid,'Ek üç alfa ve yeni grup farkları   %d %d\n',fark(5:6));
end
fprintf(fid,'Her grupta 560 tahmin var. Pozitif sınıf göz kapalı.\n');
for g = 1:6
    fprintf(fid,'%s  %d / 560  (%%%.2f)\n',char(ad(g)),R.dogru(g),R.oran(g));
end
fprintf(fid,'Ortalama alfa payı, açık ve kapalı (yüzde)   %.2f  %.2f\n',mean(R.kisiAlfa,1));
fprintf(fid,'Bant matrisi, satırlar gerçek, sütunlar tahmin. Sıra açık, kapalı.\n');
fprintf(fid,'%d  %d\n',R.C.');
delta = R.kisiDogru(:,3)-R.kisiDogru(:,5);
fprintf(fid,'Bant grubu üç ayrı alfaya göre daha iyi / eşit / daha kötü kişi sayısı   %d / %d / %d\n', ...
    sum(delta>0),sum(delta==0),sum(delta<0));
fprintf(fid,'Kayıtlar PhysioNet EEGMMIDB 1.0.0, DOI 10.13026/C28G6P.\n');
fprintf(fid,'Ana deney S001-S020 LOSO. Ek sabit model S001-S020 eğitim, S021-S040 test.\n');
end

function grafikKaydet(j,R,dosya)
% Çizimler doğrudan MATLAB nesneleridir. Hiçbir hazır görsel yüklenmez.
mavi = [0.00 0.33 0.62]; turuncu = [0.78 0.29 0.06];
yesil = [0.00 0.44 0.37]; koyu = [0.07 0.18 0.26];
gri = [0.32 0.42 0.50];
fig = figure('Visible','off','Color','w','Units','pixels', ...
    'Position',[65 60 1100 600],'NumberTitle','off','MenuBar','none','ToolBar','none');
temizle = onCleanup(@() delete(fig)); %#ok<NASGU>
if isprop(fig,'Theme')
    try
        fig.Theme = 'light';
    catch
        % Aşağıda renkler ayrıca açıkça atanır.
    end
end
set(fig,'DefaultAxesFontName','Arial','DefaultAxesFontSize',16, ...
    'DefaultTextFontName','Arial','DefaultTextColor',koyu);
if j~=1
    ax = axes('Parent',fig);
    bicim(ax,koyu);
end
switch j
    case 1
        id = 2*R.fs+(1:2*R.fs);
        renkler = [mavi;turuncu];
        baslik = {'Göz açık','Göz kapalı'};
        lim = 25*ceil(max(abs(R.ornek(id,2:3)),[],'all')/25);
        for k = 1:2
            ax = subplot(2,1,k,'Parent',fig);
            bicim(ax,koyu);
            plot(ax,(id-1)/R.fs,R.ornek(id,k+1),'LineWidth',1.7,'Color',renkler(k,:));
            xlim(ax,[2 4]); ylim(ax,[-lim lim]); xticks(ax,2:0.5:4);
            title(ax,[baslik{k} '  /  S001, Oz, FIR çıkışı'],'Color',koyu);
            ylabel(ax,'Gerilim (µV)');
            if k==2, xlabel(ax,'Zaman (s)'); end
        end
    case 2
        id = 2*R.fs+(1:4*R.fs);
        t = (id-1)/R.fs;
        a = plot(ax,t,R.ornek(id,1),'Color',mavi,'LineWidth',1.4);
        b = plot(ax,t,R.ornek(id,2),'Color',turuncu,'LineWidth',1.7);
        xlabel(ax,'Zaman (s)'); ylabel(ax,'Gerilim (µV)'); xlim(ax,[2 6]);
        title(ax,'Göz açık kaydında 2–30 Hz FIR filtresinin etkisi  /  S001, Oz','Color',koyu);
        aciklama(ax,[a b],{'Ham EEG','FIR çıkışı'},koyu);
    case 3
        p = [mean(R.spektrum(:,R.Y==0),2) mean(R.spektrum(:,R.Y==1),2)];
        db = 10*log10(p+eps);
        I = R.f>=4 & R.f<=30;
        lo = 5*floor(min(db(I,:),[],'all')/5);
        hi = 5*ceil(max(db(I,:),[],'all')/5)+2;
        patch(ax,[8 13 13 8],[lo lo hi hi],[0.88 0.95 0.91],'EdgeColor','none');
        a = plot(ax,R.f,db(:,1),'Color',mavi,'LineWidth',2.5);
        b = plot(ax,R.f,db(:,2),'Color',turuncu,'LineWidth',2.5);
        text(ax,10.5,lo+(hi-lo)*0.12,'Alfa','HorizontalAlignment','center', ...
            'Color',yesil,'FontWeight','bold','FontSize',16);
        xlim(ax,[4 30]); ylim(ax,[lo hi]); xticks(ax,[4 8 10 13 16 20 24 28 30]);
        xlabel(ax,'Frekans (Hz)'); ylabel(ax,'PSD (dB, referans 1 µV²/Hz)','Interpreter','none');
        title(ax,'Ortalama güç spektrumu  /  Üç kanal, her durumda 280 pencere','Color',koyu);
        aciklama(ax,[a b],{'Göz açık','Göz kapalı'},koyu);
    case 4
        B = bar(ax,1:4,R.oran(1:4),0.60,'FaceColor','flat','EdgeColor','none');
        B.CData = [mavi;mavi;yesil;mavi];
        xlim(ax,[0.45 4.55]); ylim(ax,[0 100]); xticks(ax,1:4);
        xticklabels(ax,{'Alfa ortalaması','Zaman','Bant','Birleşik'});
        yline(ax,50,'--','LineWidth',1.7,'Color',koyu);
        for k=1:4
            text(ax,k,R.oran(k)+4,yuzde(R.oran(k)),'HorizontalAlignment','center', ...
                'Color',koyu,'FontSize',17,'FontWeight','bold');
        end
        ylabel(ax,'Doğruluk (%)');
        title(ax,'Öznitelik grupları  /  5-NN, kişi bazlı doğrulama','Color',koyu);
    case 5
        grid(ax,'off'); set(ax,'YDir','reverse','TickLength',[0 0]);
        xlim(ax,[0.5 2.5]); ylim(ax,[0.5 2.5]);
        xticks(ax,1:2); yticks(ax,1:2);
        xticklabels(ax,{'Tahmin açık','Tahmin kapalı'});
        yticklabels(ax,{'Gerçek açık','Gerçek kapalı'});
        for r=1:2
            for k=1:2
                fon = [0.99 0.92 0.87]; renk = turuncu;
                if k==r, fon=[0.86 0.95 0.91]; renk=yesil; end
                rectangle(ax,'Position',[k-.49 r-.49 .98 .98],'FaceColor',fon,'EdgeColor','none');
                text(ax,k,r-.08,num2str(R.C(r,k)),'FontSize',30, ...
                    'Color',renk,'FontWeight','bold','HorizontalAlignment','center');
                oran = 100*R.C(r,k)/sum(R.C(r,:));
                text(ax,k,r+.15,yuzde(oran),'FontSize',16,'Color',koyu,'HorizontalAlignment','center');
            end
        end
        title(ax,'Bant grubu  /  Pencere sayıları ve satır yüzdeleri','Color',koyu);
    case 6
        B = bar(ax,1:20,R.sinifDogru,'grouped','EdgeColor','none','BarWidth',0.94);
        B(1).FaceColor = mavi; B(2).FaceColor = turuncu;
        xlim(ax,[0.3 20.7]); ylim(ax,[0 15]); xticks(ax,1:20); yticks(ax,0:2:14);
        xlabel(ax,'Katılımcı numarası'); ylabel(ax,'Doğru pencere sayısı (14 üzerinden)');
        title(ax,'Bant modeli hangi katılımcılarda zorlandı?','Color',koyu);
        aciklama(ax,B,{'Göz açık','Göz kapalı'},koyu);
    case 7
        delta = R.kisiDogru(:,3)-R.kisiDogru(:,5);
        B = bar(ax,1:20,delta,0.7,'FaceColor','flat','EdgeColor','none');
        Renk = repmat(yesil,20,1); Renk(delta<0,:) = repmat(turuncu,nnz(delta<0),1);
        B.CData = Renk;
        yline(ax,0,'-','LineWidth',1.1,'Color',koyu);
        xlim(ax,[0.3 20.7]); xticks(ax,1:20);
        L = max([1;abs(delta)])+1; ylim(ax,[-L L]);
        xlabel(ax,'Katılımcı numarası'); ylabel(ax,'Doğru tahmin sayısı farkı');
        title(ax,sprintf('Dokuz bant (%d) eksi üç ayrı alfa (%d)  /  Kişi başına 28 pencere', ...
            R.dogru(3),R.dogru(5)),'Color',koyu);
        for k=1:20
            d = delta(k); konum = d+0.34*sign(d);
            if d==0, konum = 0.32; end
            text(ax,k,konum,num2str(d),'HorizontalAlignment','center','FontSize',14,'Color',koyu);
        end
    case 8
        xlim(ax,[0 41]); ylim(ax,[0 104]); xticks(ax,[1 5 10 15 20 25 30 35 40]);
        yticks(ax,0:20:100);
        plot(ax,[0.5 20.5],R.oran(3)*[1 1],'--','Color',mavi,'LineWidth',1.8);
        plot(ax,[20.5 40.5],R.oran(6)*[1 1],'--','Color',turuncu,'LineWidth',1.8);
        plot(ax,[20.5 20.5],[0 103],':','Color',gri,'LineWidth',1.3);
        a = scatter(ax,1:20,100*R.kisiDogru(:,3)/28,70,mavi,'filled');
        b = scatter(ax,21:40,100*R.yeniDogru/28,70,turuncu,'filled');
        xlabel(ax,'Katılımcı numarası'); ylabel(ax,'Kişi başına doğruluk (%)');
        title(ax,'Kişi başına 28 tahmin  /  Kesikli çizgiler grup ortalamaları','Color',koyu);
        aciklama(ax,[a b],{['İlk 20, LOSO  ' yuzde(R.oran(3))], ...
            ['Yeni 20, sabit model  ' yuzde(R.oran(6))]},koyu);
end
drawnow;
try
    exportgraphics(fig,dosya,'Resolution',300,'BackgroundColor','white');
catch hata
    warning('exportgraphics yerine print kullanılıyor. %s',hata.message);
    set(fig,'PaperPositionMode','auto','InvertHardcopy','off');
    print(fig,dosya,'-dpng','-r300');
end
end

function bicim(ax,koyu)
hold(ax,'on'); box(ax,'off'); grid(ax,'on');
set(ax,'Color','white','XColor',koyu,'YColor',koyu,'GridColor',[0.52 0.61 0.68], ...
    'GridAlpha',0.30,'XGrid','off','LineWidth',1,'FontSize',16, ...
    'FontName','Arial','TickDir','out','TickLabelInterpreter','none');
end

function aciklama(ax,nesne,metin,koyu)
legend(ax,nesne,metin,'Location','northoutside','Orientation','horizontal', ...
    'Box','off','TextColor',koyu,'FontSize',15,'Interpreter','none');
end

function s = yuzde(x)
s = strrep(sprintf('%%%.2f',x),'.',',');
end
