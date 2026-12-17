package eval;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import org.openqa.selenium.By;
import org.openqa.selenium.JavascriptExecutor;
import org.openqa.selenium.Keys;
import org.openqa.selenium.WebDriver;
import org.openqa.selenium.WebElement;
import org.openqa.selenium.chrome.ChromeDriver;
import org.openqa.selenium.chrome.ChromeOptions;
import widgetlocator.Locator;
import widgetlocator.WidgetLocator;

import java.io.File;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.time.Duration;
import java.util.ArrayList;
import java.util.List;

/**
 * Runs the Similo authors' own WidgetLocator code (compiled unmodified from the clone) as a healer.
 * CLI: scenarios.json A B out.json [login.json]   (login may also come from env LOGIN)
 * Extraction (getLocators) and scoring (similo / calcSimilarityScore) are the authors' methods; this class only
 * drives the browser, picks the target out of the authors' extracted list, and writes records. See NOTES.md.
 */
public class RunSimilo2 {
    static final int HTML_MAX = 1500;

    static WebDriver newDriver() {
        ChromeOptions o = new ChromeOptions();
        o.addArguments("--headless=new", "--no-sandbox", "--disable-dev-shm-usage", "--window-size=" + System.getenv().getOrDefault("SIMILO2_WINDOW", "1280,900"), "--no-proxy-server");
        ChromeDriver d = new ChromeDriver(o);
        d.manage().timeouts().pageLoadTimeout(Duration.ofSeconds(30));
        return d;
    }

    static void login(WebDriver d, String base, JsonNode lg) throws Exception {
        d.get(base + lg.get("path").asText());
        Thread.sleep(2500);
        d.findElement(By.cssSelector(lg.get("userSel").asText())).sendKeys(lg.get("user").asText());
        WebElement pw = d.findElement(By.cssSelector(lg.get("passSel").asText()));
        pw.sendKeys(lg.get("pass").asText());
        pw.sendKeys(Keys.ENTER);
        Thread.sleep(5000);
        System.out.println("LOGIN " + base + " -> " + d.getCurrentUrl());
    }

    static String cut(String s) { return s == null ? null : s.substring(0, Math.min(HTML_MAX, s.length())); }

    static ObjectNode props(ObjectMapper om, Locator l, String[] names) {
        ObjectNode n = om.createObjectNode();
        for (String k : names) n.put(k, l.getMetadata(k));
        for (String k : new String[]{"x", "y", "width", "height"}) n.put(k, l.getMetadata(k));
        return n;
    }

    public static void main(String[] args) throws Exception {
        if (args.length < 4) { System.err.println("usage: RunSimilo2 <scenarios.json> <A> <B> <out.json> [login.json]"); System.exit(2); }
        String scen = args[0], A = args[1], B = args[2], out = args[3];
        String loginPath = args.length > 4 ? args[4] : System.getenv("LOGIN");
        long waitMs = Long.parseLong(System.getenv().getOrDefault("SIMILO2_WAIT_MS", "4500"));
        for (String need : new String[]{"javascript.js", "apps", "bin/drivers/chromedriver.exe"})
            if (!new File(need).exists()) throw new IllegalStateException("cwd must be the Similo2 work dir (missing " + need + "); use run.sh");

        ObjectMapper om = new ObjectMapper();
        JsonNode scenarios = om.readTree(new File(scen));
        String capture = Files.readString(new File(System.getProperty("capture.js")).toPath(), StandardCharsets.UTF_8);

        // Adaptation 1: the authors' only constructor runs their experiment loop. With first app index 1 and end index 0
        // the loop body never executes; the constructor only starts and quits one throwaway ChromeDriver.
        WidgetLocator wl = new WidgetLocator(new String[]{"1", "0"});

        // Adaptation 2: reflection on private members (no source change).
        Field fDriver = WidgetLocator.class.getDeclaredField("webDriver"); fDriver.setAccessible(true);
        Field fLocators = WidgetLocator.class.getDeclaredField("LOCATORS"); fLocators.setAccessible(true);
        Field fTags = WidgetLocator.class.getDeclaredField("elementsToExtract"); fTags.setAccessible(true);
        Method mSimilo = WidgetLocator.class.getDeclaredMethod("similo", Locator.class, List.class); mSimilo.setAccessible(true);
        Method mCalc = WidgetLocator.class.getDeclaredMethod("calcSimilarityScore", Locator.class, Locator.class); mCalc.setAccessible(true);
        Method mLoad = WidgetLocator.class.getDeclaredMethod("loadTextFile", String.class); mLoad.setAccessible(true);
        String[] LOCATORS = (String[]) fLocators.get(null);
        String tags = (String) fTags.get(wl);
        String authorsJs = (String) mLoad.invoke(wl, "javascript.js");

        String jsFindByLocator = "var l=arguments[0],v=arguments[1]; return l==='id'?document.getElementById(v):document.querySelector(v);";
        String jsXPath = authorsJs + "return getXPath(arguments[0]);";
        String jsFindByXPath = authorsJs + "var xp=arguments[0]; var all=document.querySelectorAll(arguments[1]);"
                + "for(var i=0;i<all.length;i++){ if(getXPath(all[i]).trim().toLowerCase()===xp) return all[i]; } return null;";

        WebDriver dA = newDriver(), dB = newDriver();
        JavascriptExecutor jA = (JavascriptExecutor) dA, jB = (JavascriptExecutor) dB;
        ArrayNode results = om.createArrayNode();
        try {
            System.out.println("VIEWPORT A " + jA.executeScript("return innerWidth+'x'+innerHeight") + " B " + jB.executeScript("return innerWidth+'x'+innerHeight"));
            if (loginPath != null && !loginPath.isEmpty()) {
                JsonNode lg = om.readTree(new File(loginPath));
                login(dA, A, lg); login(dB, B, lg);
            }
            String cur = null;
            List<Locator> targetsA = null, candsB = null;
            for (JsonNode s : scenarios) {
                ObjectNode r = om.createObjectNode();
                String id = s.get("id").asText(), page = s.get("page").asText();
                r.put("id", id); r.put("page", page); r.set("locator", s.get("locator"));
                String by = s.get("locator").get("by").asText(), val = s.get("locator").get("value").asText();
                try {
                    if (!page.equals(cur)) {
                        try { dA.get(A + page); } catch (Exception e) { /* same as similo.js: continue after load timeout */ }
                        try { dB.get(B + page); } catch (Exception e) { }
                        Thread.sleep(waitMs);
                        cur = page;
                        fDriver.set(wl, dA); targetsA = wl.getLocators();   // authors' extraction on A
                        fDriver.set(wl, dB); candsB = wl.getLocators();     // authors' extraction on B
                    }
                    WebElement el = (WebElement) jA.executeScript(jsFindByLocator, by, val);
                    if (el == null) { r.put("status", "not_found_on_A"); results.add(r); log(om, out, results, r); continue; }
                    r.set("before_fp", om.readTree((String) jA.executeScript(capture, el)));
                    r.put("before_html", cut((String) jA.executeScript("return arguments[0].outerHTML", el)));
                    if (targetsA == null || candsB == null) throw new IllegalStateException("authors' getLocators() returned null on " + (targetsA == null ? "A" : "B"));

                    // Same selection rule as the authors' getLocatorForElement(): the extracted locator whose xpath equals the target xpath.
                    String xpA = (String) jA.executeScript(jsXPath, el);
                    r.put("before_xpath", xpA);
                    Locator target = null;
                    for (Locator l : targetsA) if (xpA.trim().toLowerCase().equals(l.getMetadata("xpath"))) { target = l; break; }
                    if (target == null) {
                        r.put("status", "target_not_extracted_by_similo"); r.put("healed", false); r.put("candidates", candsB.size());
                        results.add(r); log(om, out, results, r); continue;
                    }
                    r.set("similo_target", props(om, target, LOCATORS));
                    r.put("candidates", candsB.size());
                    r.put("locator_still_matches_on_B", jB.executeScript(jsFindByLocator, by, val) != null);
                    if (candsB.isEmpty()) { r.put("status", "ok"); r.put("healed", false); results.add(r); log(om, out, results, r); continue; }

                    // Authors' scoring + selection. A fresh document-order copy is passed because similo() sorts its argument in place.
                    List<Locator> ranked = new ArrayList<>(candsB);
                    Locator best = (Locator) mSimilo.invoke(wl, target, ranked);
                    double score = best.getScore();
                    Double secondAuthors = ranked.size() > 1 ? ranked.get(1).getScore() : null;

                    // Audit: authors' calcSimilarityScore on every candidate without the max-score pruning used inside similo().
                    double top = -1, second = -1; int ties = 0;
                    for (Locator c : candsB) {
                        double sc = (Double) mCalc.invoke(wl, target, c);
                        if (sc > top) { second = top; top = sc; } else if (sc > second) second = sc;
                    }
                    for (Locator c : candsB) if ((int) ((Double) mCalc.invoke(wl, target, c) * 1000) == (int) (top * 1000)) ties++;

                    WebElement after = (WebElement) jB.executeScript(jsFindByXPath, best.getMetadata("xpath"), tags);
                    if (after == null) throw new IllegalStateException("best candidate could not be re-located on B by xpath " + best.getMetadata("xpath"));
                    r.put("status", "ok");
                    r.put("healed", true);
                    r.set("after_fp", om.readTree((String) jB.executeScript(capture, after)));
                    r.put("after_html", cut((String) jB.executeScript("return arguments[0].outerHTML", after)));
                    r.put("after_tag", best.getMetadata("tag"));
                    r.put("after_text", (String) jB.executeScript("var e=arguments[0]; return ((e.innerText||e.textContent||'').trim()||e.value||e.getAttribute('placeholder')||'').toString().trim().slice(0,200);", after));
                    r.put("after_xpath", (String) jB.executeScript(jsXPath, after));
                    r.put("same_as_locator_on_B", (Boolean) jB.executeScript("var l=arguments[1],v=arguments[2]; var e=l==='id'?document.getElementById(v):document.querySelector(v); return e===arguments[0];", after, by, val));
                    r.put("similo_score", score);
                    if (secondAuthors != null) r.put("similo_second", secondAuthors); else r.putNull("similo_second");
                    r.put("similo_best_unpruned", top);
                    if (second >= 0) r.put("similo_second_unpruned", second); else r.putNull("similo_second_unpruned");
                    r.put("similo_ties_at_best", ties);
                    r.set("similo_best", props(om, best, LOCATORS));
                } catch (Exception e) {
                    Throwable t = e.getCause() != null && e instanceof java.lang.reflect.InvocationTargetException ? e.getCause() : e;
                    r.put("status", "error");
                    String m = t.getClass().getSimpleName() + ": " + String.valueOf(t.getMessage()).split("\n")[0];
                    r.put("error", m.substring(0, Math.min(200, m.length())));
                }
                results.add(r);
                log(om, out, results, r);
            }
        } finally {
            om.writerWithDefaultPrettyPrinter().writeValue(new File(out), results);
            try { dA.quit(); } catch (Exception e) { }
            try { dB.quit(); } catch (Exception e) { }
        }
    }

    static void log(ObjectMapper om, String out, ArrayNode results, ObjectNode r) throws Exception {
        om.writerWithDefaultPrettyPrinter().writeValue(new File(out), results);
        System.out.println("SIM2 " + r.path("id").asText() + " " + r.path("status").asText()
                + (r.has("similo_score") ? String.format(" %.3f", r.get("similo_score").asDouble()) : "")
                + " | " + r.path("before_fp").path("role").asText() + " " + r.path("before_fp").path("name")
                + " -> " + r.path("after_fp").path("role").asText() + " " + r.path("after_fp").path("name"));
    }
}
