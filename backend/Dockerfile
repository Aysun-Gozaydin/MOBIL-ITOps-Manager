# ITOps Manager backend imajı (Render için). İki aşama: derle, sonra yalnızca JRE ile çalıştır.
# Gizli değerler (DB_URL, DB_USERNAME, DB_PASSWORD, JWT_SECRET) imaja YAZILMAZ; çalışırken ortam değişkeniyle verilir.

# --- 1. aşama: Maven ile jar üret (testler burada çalışmaz; testler yerelde test veritabanıyla koşar) ---
FROM maven:3.9-eclipse-temurin-25 AS build
WORKDIR /app
COPY pom.xml .
RUN mvn -q -B dependency:go-offline
COPY src ./src
RUN mvn -q -B package -DskipTests && cp target/*.jar app.jar

# --- 2. aşama: çalışma imajı ---
FROM eclipse-temurin:25-jre
WORKDIR /app
# Uygulama root olmayan bir kullanıcıyla çalışır.
RUN useradd --system --uid 10001 itops
COPY --from=build /app/app.jar app.jar
USER itops

# Render ücretsiz planı: 512 MB RAM, 0.1 CPU.
# MaxRAMPercentage: heap konteyner belleğinin %60'ı (~300 MB); kalan pay metaspace, thread ve JVM'in kendisi için.
# SerialGC: tek çekirdekte en az bellek ve iş parçacığı kullanan çöp toplayıcı.
# TieredStopAtLevel=1: yavaş CPU'da daha hızlı açılış (uyanma süresi kısalır).
# Xms256m: heap baştan 256 MB açılır. Yoksa ~7 MB'den başlayıp açılışta ~180 kez GC yapıyor (yerel ölçüm: 183 -> 16).
#   Bellek hesabı (yerel NMT, 2026-12-18): heap en fazla ~320 MB + metaspace/class ~77 + code 14 + symbol 17 + thread/GC/diğer ~10
#   = ~440 MB üst sınır; ölçülen RSS 287 MB. 512 MB'ye sığar ama pay dar: heap yüzdesi artırılmamalı.
# ActiveProcessorCount=1: JVM tek çekirdekte olduğunu bilir; GC ve JIT gereksiz thread açmaz.
# ExitOnOutOfMemoryError: bellek biterse takılı kalmak yerine çıkar, Render yeniden başlatır.
# -Xlog:gc / -Xlog:safepoint (tanılama): her GC'yi ve JVM'in bütün thread'leri durdurduğu anları log'a yazar;
#   takılmanın GC veya CPU kısıtlamasından gelip gelmediğini gösterir.
ENV JAVA_TOOL_OPTIONS="-Xms256m -XX:MaxRAMPercentage=60 -XX:+UseSerialGC -XX:TieredStopAtLevel=1 -Xss512k -XX:ActiveProcessorCount=1 -XX:+ExitOnOutOfMemoryError -Xlog:gc:stdout:time,uptime -Xlog:safepoint:stdout:time,uptime"

# Render PORT ortam değişkenini verir; application.properties bunu okur (yoksa 8080).
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
