package eval;

import com.epam.healenium.SelfHealingDriver;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import org.openqa.selenium.*;
import org.openqa.selenium.chrome.ChromeDriver;
import org.openqa.selenium.chrome.ChromeOptions;

import java.io.File;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;

/** Real release pairs: record a locator on release A, then call findElement on release B so Healenium heals. */
public class RunReal {
    static String psql(String sql) throws Exception {
        Process p = new ProcessBuilder("docker","exec","postgres-db","psql","-U","healenium_user","-d","healenium","-tA","-c",sql).redirectErrorStream(true).start();
        String o = new String(p.getInputStream().readAllBytes(), StandardCharsets.UTF_8); p.waitFor(); return o.trim();
    }
    static By by(JsonNode loc) {
        String v = loc.get("value").asText();
        return loc.get("by").asText().equals("id") ? By.id(v) : By.cssSelector(v);
    }
    static WebElement waitFor(WebDriver d, By by, long ms) throws Exception {
        long end = System.currentTimeMillis() + ms;
        while (System.currentTimeMillis() < end) { var l = d.findElements(by); if (!l.isEmpty()) return l.get(0); Thread.sleep(300); }
        return null;
    }
    public static void main(String[] args) throws Exception {
        String scen = args[0], A = args[1], B = args[2], out = args[3];
        ObjectMapper om = new ObjectMapper();
        JsonNode scenarios = om.readTree(new File(scen));
        String capture;
        try (InputStream in = RunReal.class.getResourceAsStream("/capture.js")) { capture = new String(in.readAllBytes(), StandardCharsets.UTF_8); }
        ChromeOptions opts = new ChromeOptions();
        opts.addArguments("--headless=new", "--no-sandbox", "--disable-dev-shm-usage", "--window-size=1280,900", "--no-proxy-server");
        WebDriver delegate = new ChromeDriver(opts);
        SelfHealingDriver driver = SelfHealingDriver.create(delegate);
        JavascriptExecutor js = (JavascriptExecutor) delegate;
        ArrayNode results = om.createArrayNode();
        if (args.length > 4) {
            JsonNode lg = om.readTree(new File(args[4]));
            for (String base : new String[]{A, B}) {
                delegate.get(base + lg.get("path").asText()); Thread.sleep(4000);
                delegate.findElement(By.cssSelector(lg.get("userSel").asText())).sendKeys(lg.get("user").asText());
                WebElement pw = delegate.findElement(By.cssSelector(lg.get("passSel").asText()));
                pw.sendKeys(lg.get("pass").asText()); pw.sendKeys(Keys.ENTER); Thread.sleep(5500);
                System.out.println("LOGIN " + base + " -> " + delegate.getCurrentUrl());
            }
        }
        try {
            for (JsonNode s : scenarios) {
                ObjectNode r = om.createObjectNode();
                String id = s.get("id").asText(); r.put("id", id); r.put("page", s.get("page").asText()); r.set("locator", s.get("locator"));
                By locator = by(s.get("locator"));
                try {
                    psql("TRUNCATE healenium.healing_result, healenium.healing, healenium.report, healenium.selector CASCADE");
                    delegate.get(A + s.get("page").asText());
                    if (waitFor(delegate, locator, 20000) == null) { r.put("status", "not_found_on_A"); results.add(r); System.out.println("RESULT " + id + " not_found_on_A"); continue; }
                    Thread.sleep(800);
                    WebElement orig = driver.findElement(locator);
                    r.set("before_fp", om.readTree((String) js.executeScript(capture, orig)));
                    r.put("before_html", (String) js.executeScript("return arguments[0].outerHTML", orig));
                    Thread.sleep(1500);
                    delegate.get(B + s.get("page").asText());
                    Thread.sleep(6000);
                    r.put("url_after", delegate.getCurrentUrl());
                    r.put("locator_still_matches_without_healing", !delegate.findElements(locator).isEmpty());
                    try {
                        WebElement healed = driver.findElement(locator);
                        r.put("healed", true);
                        r.put("after_html", (String) js.executeScript("return arguments[0].outerHTML.replace(' style=\"border: 3px solid red;\"', '')", healed));
                        r.set("after_fp", om.readTree((String) js.executeScript(capture, healed)));
                    } catch (NoSuchElementException e) { r.put("healed", false); }
                    Thread.sleep(700);
                    String db = psql("select json_agg(json_build_object('score',score,'success_healing',success_healing,'healed_locator',locator)) from healenium.healing_result");
                    r.set("hlm_healing_result", db.isEmpty() ? null : om.readTree(db));
                    r.put("status", "ok");
                } catch (Exception e) { r.put("status", "error"); r.put("error", e.getClass().getSimpleName() + ": " + String.valueOf(e.getMessage()).split("\n")[0]); }
                results.add(r);
                System.out.println("RESULT " + id + " healed=" + r.path("healed") + " -> " + r.path("after_html").asText("").replaceAll("\\s+"," ").substring(0, Math.min(140, r.path("after_html").asText("").replaceAll("\\s+"," ").length())));
                om.writerWithDefaultPrettyPrinter().writeValue(new File(out), results);
            }
        } finally { driver.quit(); }
    }
}
