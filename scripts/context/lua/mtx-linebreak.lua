if not modules then modules = { } end modules ['mtx-linebreak'] = {
    version   = 1.001,
    comment   = "companion to mtxrun.lua",
    author    = "Hans Hagen & Mikael Sundqvist & Claude 2026-11",
    copyright = "PRAGMA ADE / ConTeXt Development Team",
    license   = "see context related readme files"
}

-- When we (Keith, Mikael, Hans) explored ways to improve parpass definitions we
-- involved Claude, because at Keith's end it had some questions and was running
-- various tests. At Mikaels machine we involved Claude too because at that time he
-- was working on a document where mathbookpasses were not delivering on relative
-- narrow paragraphs (expansion went a bit over the top). Claude then made many more
-- tests and reported detailed analysis of what was going on. It had made a \PYTHON\
-- script for it that used some additional statistics provided by the tracker
-- features. At some point we decided it made sense to replace the \PYTHON\ script
-- by a \LUA\ one that fit into the way we do things. This was done by Claude with
-- feedback from our end; we integrated the additional to be tracked info
-- efficiently in what was already there. This way users can also use this advanced
-- tracing and we can use it in documentation as well.

-- Reports on the files written by \enabletrackers[paragraphs.passes.collect=label]
-- (spac-pas.lmt): <jobname>-parpasses.lua.

local helpinfo = [[
<?xml version="1.0"?>
<application>
 <metadata>
  <entry name="name">mtx-linebreak</entry>
  <entry name="detail">Reports on collected par builder data</entry>
  <entry name="version">1.00</entry>
 </metadata>
 <flags>
  <category name="basic">
   <subcategory>
    <flag name="summary"><short>one row of measures per group (default)</short></flag>
    <flag name="by" value="label|passes|subpass|file|job"><short>how to group paragraphs (default: label, equal labels in several files are taken together)</short></flag>
    <flag name="match" value="pattern"><short>only paragraphs whose label matches this lua pattern</short></flag>
    <flag name="compare"><short>compare two runs (two files) or the first two groups (after --match) paragraph by paragraph</short></flag>
    <flag name="worst" value="n"><short>the n worst paragraphs (default 10)</short></flag>
    <flag name="sort" value="space|expansion|shrink|badness|hyphens"><short>criterium for --worst (default space)</short></flag>
    <flag name="words"><short>the hyphenated words per group (as broken, with counts; * is an explicit hyphen)</short></flag>
    <flag name="definitions"><short>explain the measures</short></flag>
   </subcategory>
  </category>
 </flags>
 <examples>
  <category>
   <title>Examples</title>
   <subcategory>
    <example><command>mtxrun --script linebreak mybook</command></example>
    <example><command>mtxrun --script linebreak --by=subpass mybook</command></example>
    <example><command>mtxrun --script linebreak --compare old-run new-run</command></example>
    <example><command>mtxrun --script linebreak --compare --match="^even" mybook</command></example>
    <example><command>mtxrun --script linebreak --worst=20 --sort=expansion mybook</command></example>
   </subcategory>
  </category>
 </examples>
</application>
]]

local application = logs.application {
    name     = "mtx-linebreak",
    banner   = "Reports on collected par builder data 1.00",
    helpinfo = helpinfo,
}

local report     = application.report
local formatted  = string.formatted
local find       = string.find
local abs        = math.abs
local sortedkeys = table.sortedkeys

scripts           = scripts           or { }
scripts.linebreak = scripts.linebreak or { }

local definitions = [[
All percentages are of lines, except where noted. Body lines are all lines except the
last one of a paragraph (more precisely: lines without infinite stretch).

paragraphs    number of paragraphs
lines         number of lines
subpass       mean number of the subpass that delivered the paragraph (1 is the first), of the
              paragraphs that went through the subpasses (not the ones that were already done
              before them, by the pretolerance or tolerance pass)
hyphens       lines that end with a hyphen (of all lines)
2hy           lines that end with a hyphen and follow a line that ends with a hyphen (count)
3hy           runs of three or more hyphenated lines (count)
loose         body lines whose spaces are more than 50% wider than their natural width
vloose        body lines whose spaces are more than 80% wider than their natural width
b>200         body lines with a glue badness above 200 (after expansion)
e>1 .. e>2.5  body lines with more than 1, 1.5, 2 or 2.5% glyph stretch
s>0.5         body lines with more than 0.5% glyph shrink
jumps         pairs of neighbouring body lines whose space change differs by more than 40
              (percentage of pairs)
flips         pairs of neighbouring body lines with spaces where one stretches and the other
              shrinks by a visible amount: glyphs at least 1% each way, or spaces at least
              20% each way (percentage of pairs)
math          lines that end inside a formula (count)
overfull      paragraphs with an overfull line (count)
]]

-- loading

local function loadfile_safe(name)
    local f = loadfile(name,"t",{ })
    if f then
        local ok, data = pcall(f)
        if ok and type(data) == "table" then
            return data
        end
    end
end

local function loadjob(name)
    local candidates = { name, name .. "-parpasses.lua", file.removesuffix(name) .. "-parpasses.lua" }
    for i=1,#candidates do
        local c = candidates[i]
        if lfs.isfile(c) then
            local data = loadfile_safe(c)
            if data and data.paragraphs then
                data.filename = c
                if (data.version or 1) >= 2 then
                    -- integers in the file: expansion in 0.001%, space in 0.1%; we divide
                    -- once here so that all measures below work in percent
                    local paragraphs = data.paragraphs
                    for i=1,#paragraphs do
                        local lines = paragraphs[i].lines
                        for j=1,#lines do
                            local l = lines[j]
                            local e = l.expansion
                            local s = l.space
                            if e then
                                l.expansion = e / 1000
                            end
                            if s then
                                l.space = s / 10
                            end
                        end
                    end
                end
                return data
            else
                report("invalid file %a",c)
                return
            end
        end
    end
    report("no data for %a",name)
end

local keys = {
    label   = function(p,job) return tostring(p.label) end,
    passes  = function(p,job) return tostring(p.passes) end,
    subpass = function(p,job) return formatted("%s:%02i",tostring(p.passes),p.subpass) end,
    file    = function(p,job) return tostring(p.file) end,
    job     = function(p,job) return job end,
}

local function groups(files,by,match)
    local getkey = keys[by] or keys.label
    local list   = { }
    local order  = { }
    for i=1,#files do
        local data = loadjob(files[i])
        if data then
            local job = files[i]
            local paragraphs = data.paragraphs
            for j=1,#paragraphs do
                local p   = paragraphs[j]
                if not match or find(tostring(p.label),match) then
                    local key = getkey(p,job)
                    local g = list[key]
                    if not g then
                        g = { }
                        list[key] = g
                        order[#order+1] = key
                    end
                    g[#g+1] = p
                end
            end
        end
    end
    return list, order
end

-- measures

local function isbody(l)
    return not l.last
end

local function flip(a,b,t)
    return a * b < 0 and abs(a) >= t and abs(b) >= t
end

local function measure(paragraphs)
    local m = {
        paragraphs = #paragraphs, lines = 0, body = 0, pairs = 0, spacepairs = 0, subpass = 0, subpassed = 0,
        hyphens = 0, hy2 = 0, hy3 = 0, loose = 0, vloose = 0, bad200 = 0,
        e10 = 0, e15 = 0, e20 = 0, e25 = 0, s05 = 0, jumps = 0, flips = 0, math = 0, overfull = 0,
    }
    for i=1,#paragraphs do
        local p     = paragraphs[i]
        local lines = p.lines
        local run   = 0
        local prev  = nil -- previous body line
        local prevs = nil -- previous body line with spaces
        m.lines   = m.lines + #lines
        -- only paragraphs delivered by a subpass: the ones that were done before (by the
        -- pretolerance or tolerance pass, subpass -2 and -1) would pull the mean down
        local subpass = p.subpass or 0
        if subpass >= 1 then
            m.subpass   = m.subpass   + subpass
            m.subpassed = m.subpassed + 1
        end
        if (p.overfull or 0) > 0 then
            m.overfull = m.overfull + 1
        end
        for j=1,#lines do
            local l = lines[j]
            if l.hyphen then
                m.hyphens = m.hyphens + 1
                run = run + 1
                if run >= 2 then
                    m.hy2 = m.hy2 + 1
                end
                if run == 3 then
                    m.hy3 = m.hy3 + 1
                end
            else
                run = 0
            end
            if l.math then
                m.math = m.math + 1
            end
            if isbody(l) then
                local s = l.space or 0
                local e = l.expansion or 0
                m.body = m.body + 1
                if s >  50   then m.loose  = m.loose  + 1 end
                if s >  80   then m.vloose = m.vloose + 1 end
                if (l.badness or 0) > 200 then m.bad200 = m.bad200 + 1 end
                if e >  1.0  then m.e10 = m.e10 + 1 end
                if e >  1.5  then m.e15 = m.e15 + 1 end
                if e >  2.0  then m.e20 = m.e20 + 1 end
                if e >  2.5  then m.e25 = m.e25 + 1 end
                if e < -0.5  then m.s05 = m.s05 + 1 end
                if prev then
                    m.pairs = m.pairs + 1
                    if abs(s - (prev.space or 0)) > 40 then
                        m.jumps = m.jumps + 1
                    end
                end
                prev = l
                if (l.spaces or 0) > 0 then
                    if prevs then
                        m.spacepairs = m.spacepairs + 1
                        if flip(e,prevs.expansion or 0,1) or flip(s,prevs.space or 0,20) then
                            m.flips = m.flips + 1
                        end
                    end
                    prevs = l
                end
            end
        end
    end
    return m
end

local columns = {
    { "paragraphs", "%10i",  "paragraphs" },
    { "lines",      "%6i",   "lines"      },
    { "subpass",    "%7.2f", "subpass",  "subpassed", false },
    { "hyphens",    "%7.1f", "hyphens",  "lines"      },
    { "2hy",        "%4i",   "hy2"        },
    { "3hy",        "%4i",   "hy3"        },
    { "loose",      "%6.1f", "loose",    "body"       },
    { "vloose",     "%6.1f", "vloose",   "body"       },
    { "b>200",      "%6.1f", "bad200",   "body"       },
    { "e>1",        "%5.1f", "e10",      "body"       },
    { "e>1.5",      "%5.1f", "e15",      "body"       },
    { "e>2",        "%5.1f", "e20",      "body"       },
    { "e>2.5",      "%5.1f", "e25",      "body"       },
    { "s>0.5",      "%5.1f", "s05",      "body"       },
    { "jumps",      "%5.1f", "jumps",    "pairs"      },
    { "flips",      "%5.1f", "flips",    "spacepairs" },
    { "math",       "%4i",   "math"       },
    { "overfull",   "%8i",   "overfull"   },
}

local function value(m,c)
    local v = m[c[3]]
    local d = c[4]
    if d then
        local n = m[d]
        if n == 0 then
            return 0
        elseif c[5] == false then
            return v / n
        else
            return 100 * v / n
        end
    end
    return v
end

local function width(c)
    return math.max(#c[1],#formatted(c[2],0))
end

local function header(namewidth)
    local t = { formatted("%-" .. namewidth .. "s","") }
    for i=1,#columns do
        local c = columns[i]
        t[#t+1] = formatted("%" .. width(c) .. "s",c[1])
    end
    return table.concat(t," ")
end

local function row(name,m,namewidth)
    local t = { formatted("%-" .. namewidth .. "s",name) }
    for i=1,#columns do
        local c = columns[i]
        t[#t+1] = formatted("%" .. width(c) .. "s",formatted(c[2],value(m,c)))
    end
    return table.concat(t," ")
end

local function namewidth(order)
    local w = 10
    for i=1,#order do
        w = math.max(w,#order[i])
    end
    return w
end

local function list(...)
    print(formatted(...))
end

function scripts.linebreak.summary(files,by,match)
    local data, order = groups(files,by,match)
    if #order == 0 then
        report("no paragraphs")
        return
    end
    local w = namewidth(order)
    print("")
    print(header(w))
    for i=1,#order do
        local name = order[i]
        print(row(name,measure(data[name]),w))
    end
    print("")
end

-- comparing: paragraphs are paired by position, which is fine for two runs of the same
-- document or two labels that cover the same text

local function signature(p)
    local t = { }
    local lines = p.lines
    for i=1,#lines do
        local l = lines[i]
        t[i] = (l.glyphs or 0) .. ":" .. (l.spaces or 0) .. (l.hyphen and "-" or "")
    end
    return table.concat(t," ")
end

local function maxof(p,field,sign)
    local m = 0
    local lines = p.lines
    for i=1,#lines do
        local l = lines[i]
        if not l.last then
            local v = (l[field] or 0) * sign
            if v > m then
                m = v
            end
        end
    end
    return m
end

local function where(p)
    return formatted("%s:%i",file.basename(tostring(p.file)),p.line or 0)
end

local function nofhyphens(p)
    local n = 0
    local lines = p.lines
    for i=1,#lines do
        if lines[i].hyphen then
            n = n + 1
        end
    end
    return n
end

function scripts.linebreak.compare(files,by,match,n)
    local data, order = groups(files,by,match)
    if #order < 2 then
        report("compare needs two groups, found %i",#order)
        return
    end
    local a, b = order[1], order[2]
    local pa, pb = data[a], data[b]
    local w = namewidth(order)
    print("")
    print(header(w))
    print(row(a,measure(pa),w))
    print(row(b,measure(pb),w))
    print("")
    if #pa ~= #pb then
        report("the groups have %i and %i paragraphs, pairing by position stops at %i",#pa,#pb,math.min(#pa,#pb))
    end
    local differ = { }
    for i=1,math.min(#pa,#pb) do
        if signature(pa[i]) ~= signature(pb[i]) then
            differ[#differ+1] = i
        end
    end
    list("%i of %i paragraphs break differently",#differ,math.min(#pa,#pb))
    if #differ > 0 then
        print("")
        list("first: %s, second: %s",a,b)
        print("")
        list("%-28s %15s %15s %15s %15s %15s","paragraph","lines","hyphens","loosest space","most stretch","subpass")
        for k=1,math.min(n,#differ) do
            local i = differ[k]
            local x, y = pa[i], pb[i]
            list("%-28s %7i %7i %7i %7i %7.1f %7.1f %7.2f %7.2f %7i %7i",
                formatted("%4i %s",i,where(x)),
                #x.lines,
                #y.lines,
                nofhyphens(x),
                nofhyphens(y),
                maxof(x,"space",    1),
                maxof(y,"space",    1),
                maxof(x,"expansion",1),
                maxof(y,"expansion",1),
                x.subpass,
                y.subpass
            )
        end
        if #differ > n then
            list("... and %i more (use --worst=n to see more)",#differ-n)
        end
    end
    print("")
end

-- the hyphenated words

function scripts.linebreak.words(files,by,match)
    local data, order = groups(files,by,match)
    for i=1,#order do
        local name     = order[i]
        local g        = data[name]
        local words    = { }
        local explicit = { }
        local total    = 0
        for j=1,#g do
            local lines = g[j].lines
            for k=1,#lines do
                local l = lines[k]
                local w = l.word
                if w then
                    words[w] = (words[w] or 0) + 1
                    explicit[w] = explicit[w] or l.explicit
                    total = total + 1
                end
            end
        end
        local keys = sortedkeys(words)
        print("")
        list("%s: %i hyphenated words, %i different",name,total,#keys)
        print("")
        local t = { }
        for k=1,#keys do
            local w = keys[k]
            t[k] = formatted("%s%s%s",w,explicit[w] and "*" or "",words[w] > 1 and formatted(" (%i)",words[w]) or "")
        end
        -- wrap at about 100 characters
        local line, n = { }, 0
        for k=1,#t do
            if n > 0 and n + #t[k] + 2 > 100 then
                print("  " .. table.concat(line,", ") .. ",")
                line, n = { }, 0
            end
            line[#line+1] = t[k]
            n = n + #t[k] + 2
        end
        if #line > 0 then
            print("  " .. table.concat(line,", "))
        end
    end
    print("")
end

-- the worst paragraphs

local criteria = {
    space     = function(p) return maxof(p,"space",1)      end,
    expansion = function(p) return maxof(p,"expansion",1)  end,
    shrink    = function(p) return maxof(p,"expansion",-1) end,
    badness   = function(p) return maxof(p,"badness",1)    end,
    hyphens   = function(p) return nofhyphens(p)            end,
}

function scripts.linebreak.worst(files,by,match,n,criterium)
    local data, order = groups(files,by,match)
    local action = criteria[criterium] or criteria.space
    local all = { }
    for i=1,#order do
        local name = order[i]
        local g = data[name]
        for j=1,#g do
            local p = g[j]
            all[#all+1] = { action(p), name, p }
        end
    end
    table.sort(all,function(x,y) return x[1] > y[1] end)
    print("")
    local w = namewidth(order)
    list("%-" .. w .. "s %-24s %6s %8s %8s %8s %8s  %s","group","paragraph","lines","hyphens","space","stretch","shrink","subpass")
    for i=1,math.min(n,#all) do
        local v, name, p = all[i][1], all[i][2], all[i][3]
        list("%-" .. w .. "s %-24s %6i %8i %8.1f %8.2f %8.2f  %s",name,
            where(p),
            #p.lines,nofhyphens(p),maxof(p,"space",1),maxof(p,"expansion",1),maxof(p,"expansion",-1),
            formatted("%s:%i",tostring(p.passes),p.subpass))
    end
    print("")
end

-- also used by the module m-linebreak (context --extra=linebreak), which sets
-- scripts.linebreak.library before loading this file

do
    local library = scripts.linebreak
    library.definitions = definitions
    library.loadjob     = loadjob
    library.groups      = groups
    library.measure     = measure
    library.columns     = columns
    library.value       = value
    library.signature   = signature
    library.maxof       = maxof
    library.nofhyphens  = nofhyphens
    library.where       = where
    library.criteria    = criteria
    if library.library then
        return
    end
end

-- main

local argument = environment.argument
local files    = environment.files
local by       = argument("by") or "label"
local match    = argument("match")
local n        = tonumber(argument("worst")) or tonumber(argument("n")) or 10

if type(match) ~= "string" then
    match = nil
end

if argument("exporthelp") then
    application.export(argument("exporthelp"),files[1])
elseif argument("definitions") then
    print("")
    print(definitions)
elseif #files == 0 then
    application.help()
elseif argument("compare") then
    -- two files: compare the runs, otherwise two groups within the file(s)
    if #files == 2 and not argument("by") then
        by = "job"
    end
    scripts.linebreak.compare(files,by,match,n)
elseif argument("words") then
    scripts.linebreak.words(files,by,match)
elseif argument("worst") then
    scripts.linebreak.worst(files,by,match,n,argument("sort"))
else
    scripts.linebreak.summary(files,by,match)
end
