package com.infernos.mvp;
import java.util.*;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.sql.ResultSet;
import java.sql.SQLException;
import com.fasterxml.jackson.annotation.JsonFormat;
import java.io.*;
import org.apache.poi.ss.usermodel.*;
import org.apache.poi.xssf.usermodel.XSSFWorkbook;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.*;
import org.springframework.dao.DuplicateKeyException;
@RestController @RequestMapping("/api") public class MvpController {
    final JdbcTemplate db;
    final com.fasterxml.jackson.databind.ObjectMapper json;
    final PushController push;
    final SnapshotPublisher snapshots;
    public MvpController(
        JdbcTemplate db,
        com.fasterxml.jackson.databind.ObjectMapper json,
        PushController push,
        SnapshotPublisher snapshots
    ){
        this.db=db;
        this.json=json;
        this.push=push;
        this.snapshots=snapshots;
    }
    void audit(String action,String id){
        var a=org.springframework.security.core.context.SecurityContextHolder.getContext().getAuthentication(
        );
        db.update(
            "INSERT INTO admin_activity(action,match_id,actor) VALUES(?,?,?)",
            action,
            id,
            a==null?"system":a.getName()
        );
    }
    String encode(Game g){
        try{
            return json.writeValueAsString(g);
        }catch(Exception e){
            throw new IllegalStateException(e);
        }
    }
    Game decode(String s){
        try{
            return json.readValue(s,Game.class);
        }catch(Exception e){
            throw new IllegalStateException(e);
        }
    }
    Game findLocked(String id){
        return db.query(
            "SELECT * FROM matches WHERE id=? FOR UPDATE",
            (r,i)->new Game(
                r.getString("id"),
                r.getDate("match_date").toLocalDate(),
                r.getString("opponent"),
                List.of(),
                uploadedAt(r)
            ),
            id
        ).stream().findFirst().map(g->withScores(g,scores(id))).orElseThrow(
            ()->new ResponseStatusException(HttpStatus.NOT_FOUND,"Match not found")
        );
    }
    void notifyAfterCommit(){
        org.springframework.transaction.support.TransactionSynchronizationManager.registerSynchronization(
            new org.springframework.transaction.support.TransactionSynchronization(){
                public void afterCommit(){
                    snapshots.publishLater();
                    push.broadcastLater();
                }
            }
        );
    }
    @GetMapping("/admin/activity") List<Map<String,Object>> activity(){
        return db.queryForList(
            "SELECT action,match_id,actor,occurred_at FROM admin_activity ORDER BY id DESC LIMIT 200"
        );
    }
    @GetMapping("/admin/deleted") List<Map<String,Object>> deleted(){
        return db.queryForList("SELECT id,deleted_at FROM deleted_matches ORDER BY deleted_at DESC");
    }
    @PostMapping("/admin/matches/{id}/undo") @Transactional public Game undo(
        @PathVariable String id
    ){
        var rows=db.queryForList(
            "SELECT snapshot FROM deleted_matches WHERE id=? FOR UPDATE",
            String.class,
            id
        );
        if(rows.isEmpty())throw new ResponseStatusException(HttpStatus.NOT_FOUND,"No deleted match");
        Game g=decode(rows.getFirst());
        insert(g);
        db.update("DELETE FROM deleted_matches WHERE id=?",id);
        audit("UNDO",id);
        notifyAfterCommit();
        return g;
    }
    public record Score(
        String name,
        BigDecimal mvp,
        BigDecimal batting,
        BigDecimal bowling,
        BigDecimal fielding
    ){}
    public record Game(
        String id,
        LocalDate date,
        String opponent,
        List<Score> scores,
        @JsonFormat(shape=JsonFormat.Shape.STRING) Instant uploadedAt
    ){
        public Game(String id,LocalDate date,String opponent,List<Score> scores){
            this(id,date,opponent,scores,null);
        }
    }
    static Instant uploadedAt(ResultSet r)throws SQLException{
        OffsetDateTime value=r.getObject("uploaded_at",OffsetDateTime.class);
        return value==null?null:value.toInstant();
    }
    static Game stamp(Game g, Instant when){
        return new Game(g.id(),g.date(),g.opponent(),g.scores(),when);
    }
    static Game withScores(Game g,List<Score> scores){
        return new Game(g.id(),g.date(),g.opponent(),scores,g.uploadedAt());
    }
    public record Ranking(
        long rank,
        String name,
        long matchesPlayed,
        BigDecimal mvp,
        BigDecimal batting,
        BigDecimal bowling,
        BigDecimal fielding
    ){}
    public record Backup(int version,List<Game> matches){}
    static final String[] HEAD={
        "Name",
        "MVP Points",
        "Batting Points",
        "Bowling Points",
        "Fielding Points"
    };
    static ResponseStatusException bad(String s){
        return new ResponseStatusException(HttpStatus.BAD_REQUEST,s);
    }
    static String key(String n){
        return n.strip().replaceAll("\\s+"," ").toLowerCase(Locale.ROOT);
    }
    static BigDecimal points(BigDecimal p){
        if(
            p==null||p.abs().compareTo(new BigDecimal("1000000"))>0||p.stripTrailingZeros().scale()>4
        )throw bad("Points must be numeric, within ±1,000,000 and at most 4 decimals");
        return p;
    }
    static void validate(Game g){
        if(
            g==null||g.id()==null||!g.id().matches("[A-Za-z0-9_-]{1,100}")||g.date()==null||g.date().getYear(
            )!=2027||g.opponent()==null||g.opponent().isBlank()||g.opponent().length()>150||g.scores(
            )==null||g.scores().isEmpty()||g.scores().size()>100
        )throw bad("Provide unique match ID, 2027 date, opponent and 1–100 players");
        Set<String> names=new HashSet<>();
        for(Score s:g.scores()){
            if(
                s==null||s.name()==null||s.name().isBlank()||s.name().length()>150||!names.add(
                    key(s.name())
                )
            )throw bad("Blank or duplicate player name");
            points(s.mvp());
            points(s.batting());
            points(s.bowling());
            points(s.fielding());
        }
    }
    @GetMapping("/snapshot") @Transactional(
        readOnly=true,
        isolation=org.springframework.transaction.annotation.Isolation.REPEATABLE_READ
    ) public Map<String,Object> snapshot(){
        return Map.of("ranks",leaderboard(),"matches",matches());
    }
    @GetMapping("/health") Map<String,String> health(){
        return Map.of("status","ok");
    }
    @GetMapping("/leaderboard") List<Ranking> leaderboard(){
        return db.query(
            "SELECT RANK() OVER(ORDER BY SUM(p.mvp) DESC) AS position, MIN(p.player_name) AS name, COUNT(*) AS played, SUM(p.mvp) AS mvp, SUM(p.batting) AS batting, SUM(p.bowling) AS bowling, SUM(p.fielding) AS fielding FROM performances p JOIN matches m ON m.id=p.match_id GROUP BY p.player_key ORDER BY position,name",
            (r,i)->new Ranking(
                r.getLong("position"),
                r.getString("name"),
                r.getLong("played"),
                r.getBigDecimal("mvp"),
                r.getBigDecimal("batting"),
                r.getBigDecimal("bowling"),
                r.getBigDecimal("fielding")
            )
        );
    }
    List<Score> scores(String id){
        return db.query(
            "SELECT * FROM performances WHERE match_id=? ORDER BY player_name",
            (r,i)->new Score(
                r.getString("player_name"),
                r.getBigDecimal("mvp"),
                r.getBigDecimal("batting"),
                r.getBigDecimal("bowling"),
                r.getBigDecimal("fielding")
            ),
            id
        );
    }
    @GetMapping("/matches") @Transactional(readOnly=true) public List<Game> matches(){
        return db.query(
            "SELECT * FROM matches ORDER BY match_date DESC,id",
            (r,i)->new Game(
                r.getString("id"),
                r.getDate("match_date").toLocalDate(),
                r.getString("opponent"),
                List.of(),
                uploadedAt(r)
            )
        ).stream().map(g->withScores(g,scores(g.id()))).toList();
    }
    @GetMapping("/players") @Transactional(readOnly=true) public List<Map<String,Object>> player(
        @RequestParam String name
    ){
        return db.queryForList(
            "SELECT m.id,m.match_date AS date,m.opponent,p.mvp,p.batting,p.bowling,p.fielding FROM performances p JOIN matches m ON m.id=p.match_id WHERE p.player_key=? ORDER BY m.match_date,m.id",
            key(name)
        );
    }
    @PostMapping("/admin/preview") Game preview(
        @RequestParam String id,
        @RequestParam LocalDate date,
        @RequestParam String opponent,
        @RequestParam MultipartFile file
    ){
        if(
            file.isEmpty()||file.getOriginalFilename()==null||!file.getOriginalFilename().toLowerCase(
                Locale.ROOT
            ).endsWith(".xlsx")
        )throw bad("Upload an .xlsx file");
        List<Score> scores=new ArrayList<>();
        try(var in=file.getInputStream();var w=new XSSFWorkbook(in)){
            Sheet sh=w.getSheetAt(0);
            Row header=sh.getRow(0);
            if(header==null)throw bad("Missing header");
            for(int i=0;i<HEAD.length;i++)if(
                header.getCell(i)==null||!HEAD[i].equals(
                    header.getCell(i).getStringCellValue().strip()
                )
            )throw bad("Use the fixed template headers");
            if(sh.getLastRowNum()>1000)throw bad("Too many rows");
            for(int i=1;i<=sh.getLastRowNum();i++){
                Row r=sh.getRow(i);
                if(r==null)continue;
                boolean empty=true;
                for(int j=0;j<5;j++){
                    Cell c=r.getCell(j);
                    if(c!=null&&c.getCellType()!=CellType.BLANK&&!c.toString().isBlank())empty=false;
                }
                if(empty)continue;
                String name=r.getCell(0).getStringCellValue();
                BigDecimal[] p=new BigDecimal[4];
                for(int j=0;j<4;j++){
                    Cell c=r.getCell(j+1);
                    if(c==null||c.getCellType()!=CellType.NUMERIC)throw bad(
                        "Row "+(i+1)+": enter numeric values, including zero"
                    );
                    p[j]=BigDecimal.valueOf(c.getNumericCellValue());
                }
                scores.add(new Score(name,p[0],p[1],p[2],p[3]));
            }
        }catch(ResponseStatusException e){
            throw e;
        }catch(Exception e){
            throw bad("Invalid Excel workbook or cell type");
        }
        Game g=new Game(id,date,opponent,scores);
        validate(g);
        return g;
    }
    void insert(Game g){
        validate(g);
        try{
            db.update(
                "INSERT INTO matches(id,match_date,opponent,uploaded_at) VALUES(?,?,?,?)",
                g.id(),
                g.date(),
                g.opponent().strip(),
                new org.springframework.jdbc.core.SqlParameterValue(
                    java.sql.Types.TIMESTAMP_WITH_TIMEZONE,
                    g.uploadedAt()==null?null:OffsetDateTime.ofInstant(
                        g.uploadedAt(),
                        ZoneOffset.UTC
                    )
                )
            );
        }catch(DuplicateKeyException e){
            throw new ResponseStatusException(HttpStatus.CONFLICT,"Match ID already exists");
        }
        for(Score s:g.scores())db.update(
            "INSERT INTO performances VALUES(?,?,?,?,?,?,?)",
            g.id(),
            key(s.name()),
            s.name().strip().replaceAll("\\s+"," "),
            s.mvp(),
            s.batting(),
            s.bowling(),
            s.fielding()
        );
    }
    @PostMapping("/admin/matches") @Transactional public Game create(@RequestBody Game g){
        validate(g);
        g=stamp(g,Instant.now().truncatedTo(java.time.temporal.ChronoUnit.MICROS));
        insert(g);
        db.update("DELETE FROM deleted_matches WHERE id=?",g.id());
        audit("CREATE",g.id());
        notifyAfterCommit();
        return g;
    }
    @PutMapping("/admin/matches/{id}") @Transactional public Game replace(
        @PathVariable String id,
        @RequestBody Game g
    ){
        validate(g);
        if(!id.equals(g.id()))throw bad("Match ID cannot change");
        findLocked(id);
        g=stamp(g,Instant.now().truncatedTo(java.time.temporal.ChronoUnit.MICROS));
        db.update("DELETE FROM matches WHERE id=?",id);
        insert(g);
        audit("REPLACE",id);
        notifyAfterCommit();
        return g;
    }
    @DeleteMapping("/admin/matches/{id}") @Transactional public void remove(@PathVariable String id){
        Game g=findLocked(id);
        db.update("DELETE FROM deleted_matches WHERE id=?",id);
        db.update("INSERT INTO deleted_matches(id,snapshot) VALUES(?,?)",id,encode(g));
        db.update("DELETE FROM matches WHERE id=?",id);
        audit("DELETE",id);
        notifyAfterCommit();
    }
    @GetMapping("/admin/backup") @Transactional(readOnly=true) public Backup backup(){
        return new Backup(1,matches());
    }
    @PostMapping("/admin/restore") @Transactional public Map<String,Integer> restore(
        @RequestBody Backup b
    ){
        if(b==null||b.version()!=1||b.matches()==null||b.matches().size()>2000)throw bad(
            "Unsupported backup"
        );
        Set<String> ids=new HashSet<>();
        for(Game g:b.matches()){
            validate(g);
            if(!ids.add(g.id()))throw bad("Duplicate match ID in backup");
        }
        db.update("DELETE FROM matches");
        for(Game g:b.matches()){
            insert(g);
            db.update("DELETE FROM deleted_matches WHERE id=?",g.id());
        }
        audit("RESTORE",null);
        notifyAfterCommit();
        return Map.of("restored",b.matches().size());
    }
    static ResponseEntity<byte[]> excel(String filename,String[] headers,List<Object[]> rows)throws IOException{
        try(var w=new XSSFWorkbook();var out=new ByteArrayOutputStream()){
            var sh=w.createSheet("MVP");
            var style=w.createCellStyle();
            var font=w.createFont();
            font.setBold(true);
            font.setColor(IndexedColors.WHITE.getIndex());
            style.setFont(font);
            style.setFillForegroundColor(IndexedColors.DARK_BLUE.getIndex());
            style.setFillPattern(FillPatternType.SOLID_FOREGROUND);
            var h=sh.createRow(0);
            for(int i=0;i<headers.length;i++){
                var c=h.createCell(i);
                c.setCellValue(headers[i]);
                c.setCellStyle(style);
                sh.setColumnWidth(i,(i==0?28:20)*256);
            }
            int n=1;
            for(Object[] row:rows){
                var r=sh.createRow(n++);
                for(int i=0;i<row.length;i++){
                    var c=r.createCell(i);
                    if(row[i] instanceof Number v)c.setCellValue(v.doubleValue());
                    else c.setCellValue(row[i].toString());
                }
            }
            sh.createFreezePane(0,1);
            w.write(out);
            return ResponseEntity.ok().header(
                "Content-Disposition",
                "attachment; filename="+filename
            ).contentType(
                MediaType.parseMediaType(
                    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
                )
            ).body(out.toByteArray());
        }
    }
    @GetMapping("/template") public ResponseEntity<byte[]> template()throws IOException{
        return excel("Match_MVP_Template.xlsx",HEAD,List.of());
    }
    @GetMapping("/leaderboard/export") public ResponseEntity<byte[]> export()throws IOException{
        return excel(
            "Infernos_MVP_2027.xlsx",
            new String[]{
                "Rank",
                "Name",
                "Matches Played",
                "MVP Points",
                "Batting Points",
                "Bowling Points",
                "Fielding Points"
            },
            leaderboard().stream().map(
                p->new Object[]{
                    p.rank(),
                    p.name(),
                    p.matchesPlayed(),
                    p.mvp(),
                    p.batting(),
                    p.bowling(),
                    p.fielding()
                }
            ).toList()
        );
    }
    @ExceptionHandler(ResponseStatusException.class) ResponseEntity<Map<String,String>> errors(
        ResponseStatusException e
    ){
        return ResponseEntity.status(e.getStatusCode()).body(
            Map.of("message",Objects.toString(e.getReason(),"Request failed"))
        );
    }
}
