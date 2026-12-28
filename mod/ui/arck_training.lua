-- Arck Training: training sessions with the mod's own teacher post and student role.
-- Receives from md/arck_training.xml:
--   "arckTrainingEquipped"  (param = station) -> the station is equipped with the training module;
--   "arckTrainingUnequipped" (param = station) -> the station lost its training module;
--   "arckTrainingState"     (param = station) followed by
--   "arckTrainingTeacher"   (param = teacher assigned to the station, on board or on the way, or "none") and
--   "arckTrainingStateData" (param = "idle" or "running;<end time>;<cycles done>;<cycles total>") -> session state;
--   "arckTrainingSettings"  (param = "<minutes per cycle>;<students per station>") -> settings.
-- Sends to it: AddUITriggeredEvent("ArckTraining", "start_<cycles>" | "cancel", station).
--
-- Teacher = post "arck_teacher", students = role "arck_student", both defined by the mod (libraries/posts.xml,
-- libraries/roles.xml): the game's trainees (trainee_individual / trainee_group) are never used. The game's menus know
-- nothing about these ids, so the mod provides what is needed, in the map menu (MapMenu):
-- 1. "Work somewhere else" (menu.createHireContext, menu.buttonHire): the game lists the teacher post itself on every
--    station (station connection from libraries/defaults.xml); the mod removes it from stations without the module and
--    adds the student role on equipped stations. Options refused by the mod are greyed out with a tooltip. The list
--    is a local table sorted once with table.sort: while
--    menu.createHireContext runs, table.sort is wrapped to change the list before sorting it.
-- 2. Context menu of a person (menu.createInfoContext): the game offers "Work somewhere else" and "Fire" only for some
--    roles, read with ffi.string(C.GetPersonRole(...)); while the menu is built for a student, ffi.string is wrapped to
--    report the student role as "trainee_group", one of these roles. The rows and their handlers are the game's.
-- 3. Crew tab of an equipped station (menu.setupCrewInfoSubmenuRows, mode "station"): a "Teacher" section like the
--    game's individual trainee (the teacher is hidden from "Player Employees On Board" by filtering the global GetNPCs
--    while the game's function runs), then a "Training" section: students, then duration / cost / start button, or
--    remaining time / cycles / cancel button. Order: "Training" (sort, displayed skill), "Teacher", "Students n / max",
--    "Session". Person rows: +/- for the skills, right click for the game's context menu.
--    Like the game's "Full Crew List", students can be sorted (name, skill) and one skill chosen for display (or the
--    average of the skills taught); skills where a student can no longer progress (teacher's level, morale 15) are
--    dimmed.
--    People on their way are greyed out: students arriving (not arrived) or leaving (transfer scheduled), teacher
--    arriving (assigned but not on board yet) or leaving (on board, with the post, but no longer the station's
--    teacher).
-- 4. Limits: at most maxStudents students (counting those on their way); while a session runs, its teacher and
--    students can neither leave (work somewhere else, fire) nor be joined by new ones. Applied by greying out the
--    controls (tooltip) and by refusing the action in the game's confirmation function (menu.buttonHire,
--    menu.infoSubmenuFireNPC); crew transfer: see 5. The game's crew sliders ignore the mod's role: nothing to limit
--    there.
-- 5. Crew transfer ship <-> equipped station: students listed and moved by the mod (see section 5 below); back to
--    the ship as service crew, marine or unassigned.
-- 6. Station planner (StationConfigurationMenu): at most MAX_MODULES training module per station (see section 6 below).
-- RESTRICTED CALLS: some game functions (e.g. OnlineGetUserItems, called by menu.setupCrewInfoSubmenuRows for a ship's
-- pilot inventory) refuse to run when a non-verified file, such as this one, is on the call stack ("Restricted function
-- ... called from non-verified source ... Aborting call!"). A hook that has nothing to change therefore calls
-- the game's function as a tail call (return original(...)), which removes the hook from the stack.
-- ffi types and functions not declared here (GenericActor, PeopleInfo, NPCSeed, C.AssignHiredActor, C.GetPeople2,
-- C.GetRoleTierNPCs, C.GetPersonName, C.GetPersonRole, C.HasPersonArrived, ...) are declared by the map menu
-- (ego_detailmonitor).

local ffi = require("ffi")
local C = ffi.C

local TEACHER_POST = "arck_teacher"
local STUDENT_ROLE = "arck_student"
local TEACHER_COST = 200	-- Cr per cycle, see md/arck_training.xml (StartSession)
local STUDENT_COST = 100	-- Cr per student and per cycle
local MAX_CYCLES = 48	-- longest session (md/arck_training.xml, OnUIRequest, only accepts start_1 .. start_48)

local MODULE_WARE = "module_arck_training_01"	-- see libraries/wares.xml
local MODULE_MACRO = "arck_training_module_macro"
local MAX_MODULES = 1	-- training modules per station

local TEXT_PAGE = 79314	-- t/0001-l*.xml
local TEXT_LOCKED = ReadText(TEXT_PAGE, 52)

-- Settings, sent by the MD ("arckTrainingSettings"); same defaults as md/arck_training.xml (ResetSettings).
local cycleMinutes = 30	-- game minutes per cycle
local maxStudents = 10	-- students per station

local equipped = {}		-- tonumber(station id) -> true
local sessions = {}		-- tonumber(station id) -> { station, endtime, done, total }, only while a session runs
local cycles = {}		-- tonumber(station id) -> duration chosen in the crew tab, in cycles of cycleMinutes
local teachers = {}		-- tonumber(station id) -> teacher assigned to the station (from the MD), or false
local stateStation		-- station of the last "arckTrainingState" event, waiting for its data

local function key(id)
	return id and tonumber(ConvertStringTo64Bit(tostring(id)))
end

local function textFull()
	return string.format(ReadText(TEXT_PAGE, 53), maxStudents)
end

local function isEquipped(id)
	return id ~= nil and equipped[key(id)] == true
end

local function inSession(id)
	return id ~= nil and id ~= 0 and sessions[key(id)] ~= nil
end

local function findMenu(name)
	for _, menu in ipairs(Menus) do
		if menu.name == name then
			return menu
		end
	end
end

-- ---------------------------------------------------------------------------------------------------------------
-- Teacher and students of a station

-- Teacher assigned to the station, as sent by the MD (it may still be on its way); before the first state, the entity
-- on board holding the post.
local function findTeacher(station)
	local teacher = teachers[key(station)]
	if teacher ~= nil then
		return teacher or nil
	end
	for _, npc in ipairs(GetNPCs(station) or {}) do
		local post, isplayerowned = GetComponentData(npc, "poststring", "isplayerowned")
		if isplayerowned and post == TEACHER_POST then
			return ConvertIDTo64Bit(npc)
		end
	end
end

-- Entities on board holding the teacher post (the station's teacher, and former teachers about to leave).
local function teachersOnBoard(station)
	local result = {}
	for _, npc in ipairs(GetNPCs(station) or {}) do
		local post, isplayerowned = GetComponentData(npc, "poststring", "isplayerowned")
		if isplayerowned and post == TEACHER_POST then
			table.insert(result, ConvertIDTo64Bit(npc))
		end
	end
	return result
end

-- entity: 64-bit id (findTeacher, teachersOnBoard)
local function isOnBoard(entity, station)
	return key(C.GetContextByClass(entity, "container", false)) == key(station)
end

-- Students of a station: on board only, or also those on their way.
local function countStudents(station, includearriving)
	local n = C.GetNumAllRoles()
	local buf = ffi.new("PeopleInfo[?]", n)
	n = C.GetPeople2(buf, n, station, includearriving)
	for i = 0, n - 1 do
		if ffi.string(buf[i].id) == STUDENT_ROLE then
			return buf[i].amount
		end
	end
	return 0
end

-- { seed, name, arrived, leaving } for each student, those on their way included.
local function listStudents(station)
	local students = {}
	local n = countStudents(station, true)
	if n > 0 then
		local buf = ffi.new("NPCSeed[?]", n)
		n = C.GetRoleTierNPCs(buf, n, station, STUDENT_ROLE, 0)
		for i = 0, n - 1 do
			table.insert(students, {
				seed = buf[i],
				name = ffi.string(C.GetPersonName(buf[i], station)),
				arrived = C.HasPersonArrived(station, buf[i]),
				leaving = C.IsPersonTransferScheduled(station, buf[i]),
			})
		end
		table.sort(students, function (a, b) return a.name < b.name end)
	end
	return students
end

local function isStudent(station, seed)
	return seed ~= nil and seed ~= 0 and ffi.string(C.GetPersonRole(seed, station)) == STUDENT_ROLE
end

-- Is this actor (entity, or person = seed on object) the teacher or a student of a station in session?
local function isLockedActor(entity, object, seed)
	if seed and seed ~= 0 and object then
		return inSession(object) and isStudent(object, seed)
	end
	if entity then
		for _, session in pairs(sessions) do
			local teacher = findTeacher(session.station)
			if teacher and key(teacher) == key(entity) then
				return true
			end
		end
	end
	return false
end

-- ---------------------------------------------------------------------------------------------------------------
-- 1. "Work somewhere else"

-- Same actor as the one built by menu.createHireContext / menu.buttonHire.
local function hireActor(menu)
	local npcseed = C.ConvertStringTo64Bit(tostring(menu.modeparam[4]))
	local npc, object
	if npcseed ~= 0 then
		object = ConvertIDTo64Bit(menu.modeparam[2])
	else
		npc = ConvertIDTo64Bit(menu.modeparam[2])
	end
	return { entity = npc, personcontrollable = object, personseed = npcseed }
end

local function studentOption(menu, actor, station)
	local reason = ffi.string(C.AssignHiredActor(actor, station, "", STUDENT_ROLE, true))
	local mouseovertext
	if reason ~= "" then
		mouseovertext = menu.hireReasonLookup and menu.hireReasonLookup(reason) or reason
	end
	return {
		id = "role:" .. STUDENT_ROLE, text = ReadText(TEXT_PAGE, 3), icon = "", displayremoveoption = false,
		active = reason == "", mouseovertext = mouseovertext,
	}
end

-- Is an option ("post:<id>", "role:<id>", "mission:<id>") of the hire menu hidden by the mod?
local function hireOptionHidden(target, optionid)
	local post = string.match(optionid or "", "^post:(.+)$")
	return (post == TEACHER_POST) and not isEquipped(target)
end

-- Why an option of the hire menu is refused by the mod, or nil.
local function hireBlockReason(actor, target, optionid)
	if isLockedActor(actor.entity, actor.personcontrollable, actor.personseed) then
		return TEXT_LOCKED
	end
	if isEquipped(target) and ((optionid == "post:" .. TEACHER_POST) or (optionid == "role:" .. STUDENT_ROLE)) then
		if inSession(target) then
			return TEXT_LOCKED
		end
		if (optionid == "role:" .. STUDENT_ROLE) and (countStudents(target, true) >= maxStudents) then
			return textFull()
		end
	end
end

local function hookHireContext(menu)
	local original = menu.createHireContext
	menu.createHireContext = function (frame, ...)
		local target = menu.contextMenuData and menu.contextMenuData.hireObject
		local actor = hireActor(menu)
		local isstation = target and C.IsComponentClass(target, "station") and GetComponentData(target, "isplayerowned")
		if not (isstation or isLockedActor(actor.entity, actor.personcontrollable, actor.personseed)) then
			return original(frame, ...)
		end
		local sort = table.sort
		local done = false
		local wrapped = function (list, comp)
			if (not done) and type(list) == "table" then
				done = true
				for i = #list, 1, -1 do
					if hireOptionHidden(target, list[i].id) then
						table.remove(list, i)
					end
				end
				if isstation and isEquipped(target) then
					table.insert(list, studentOption(menu, actor, target))
				end
				for _, option in ipairs(list) do
					local reason = hireBlockReason(actor, target, option.id)
					if reason then
						option.active = false
						option.mouseovertext = reason
					end
				end
			end
			return sort(list, comp)
		end
		-- the UI environment might forbid changing the standard library: fall back to the game's menu
		if not pcall(function () table.sort = wrapped end) then
			DebugError("[ArckTraining] hire menu: table.sort cannot be replaced, hire menu not changed")
			return original(frame, ...)
		end
		local ok, err = pcall(original, frame, ...)
		table.sort = sort
		if not ok then
			error(err, 0)
		end
	end

	-- the dropdown might start on a refused option: refuse the confirmation too
	local originalHire = menu.buttonHire
	menu.buttonHire = function (...)
		local data = menu.contextMenuData or {}
		if data.hireRole and not data.hireIsMission then
			local optionid = (data.hireIsPost and "post:" or "role:") .. data.hireRole
			local reason = hireBlockReason(hireActor(menu), data.hireObject, optionid)
			if (not reason) and hireOptionHidden(data.hireObject, optionid) then
				reason = "post not available on this station"
			end
			if reason then
				DebugError("[ArckTraining] hire refused (" .. optionid .. "): " .. reason)
				return
			end
		end
		return originalHire(...)
	end
end

-- ---------------------------------------------------------------------------------------------------------------
-- 2. Context menu of a person

local LOCKED_ROWS = { info_person_worksomewhere = true, info_person_fire = true }

local function hookInfoContext(menu)
	local original = menu.createInfoContext
	menu.createInfoContext = function (frame, ...)
		local data = menu.contextMenuData or {}
		local student = false
		if data.person and data.component then
			local ok, result = pcall(isStudent, data.component, data.person)
			student = ok and result
		end

		if not (student or (data.component and data.entity and isLockedActor(data.entity, data.component, nil))) then
			-- tail call: see RESTRICTED CALLS at the top of the file
			return original(frame, ...)
		end

		local result
		if student then
			-- the game builds "Work somewhere else" / "Fire" for the role "trainee_group" (among others), not for ours
			local tostr = ffi.string
			local wrapped = function (...)
				local s = tostr(...)
				if s == STUDENT_ROLE then
					return "trainee_group"
				end
				return s
			end
			if pcall(function () ffi.string = wrapped end) then
				local ok, err = pcall(function (...) result = original(frame, ...) end, ...)
				ffi.string = tostr
				if not ok then
					error(err, 0)
				end
			else
				DebugError("[ArckTraining] person context menu: ffi.string cannot be replaced, student menu not changed")
				result = original(frame, ...)
			end
		else
			result = original(frame, ...)
		end

		local ok, err = pcall(function ()
			if data.component and (student or data.entity) and isLockedActor(data.entity, data.component, data.person) then
				for _, ftable in ipairs(frame.content or {}) do
					for _, row in ipairs(ftable.rows or {}) do
						if LOCKED_ROWS[row.rowdata] and row[1] and row[1].properties then
							row[1].properties.active = false
							row[1].properties.mouseOverText = TEXT_LOCKED
						end
					end
				end
			end
		end)
		if not ok then
			DebugError("[ArckTraining] person context menu: " .. tostring(err))
		end
		return result
	end

	local originalFire = menu.infoSubmenuFireNPC
	menu.infoSubmenuFireNPC = function (controllable, entity, person, ...)
		if isLockedActor(entity, controllable, person) then
			DebugError("[ArckTraining] fire refused: " .. TEXT_LOCKED)
			menu.closeContextMenu()
			return
		end
		return originalFire(controllable, entity, person, ...)
	end
end

-- ---------------------------------------------------------------------------------------------------------------
-- 3. Training section of the crew tab

local function refreshCrewTab(station)
	local menu = findMenu("MapMenu")
	if menu and menu.infoSubmenuObject and key(menu.infoSubmenuObject) == key(station) and menu.refreshInfoFrame then
		pcall(menu.refreshInfoFrame)
	end
end

-- Skills shown in the "Training" section. Display choice and sort order are shared by all equipped stations.
-- crewSkill: "trained" (average of the skills taught, i.e. all but morale) or a skill id ("piloting", "morale", ...);
-- crewSort: "name", "name_inv", "skill" (best first), "skill_inv".
local crewSkill = "trained"
local crewSort = "name"

-- { { id, textid, descriptionid } } for all skills, in the game's order (nil if unavailable).
local skillCatalog
local function getSkillCatalog(fallbackseed, station)
	if skillCatalog then
		return skillCatalog
	end
	pcall(ffi.cdef, "uint32_t GetSkills(SkillInfo* result, uint32_t resultlen);")
	local ok, list = pcall(function ()
		local n = C.GetNumSkills()
		local buf = ffi.new("SkillInfo[?]", n)
		n = C.GetSkills(buf, n)
		local result = {}
		for i = 0, n - 1 do
			table.insert(result, { id = ffi.string(buf[i].id), textid = buf[i].textid, descriptionid = buf[i].descriptionid })
		end
		return result
	end)
	if not ok or #list == 0 then
		if not fallbackseed then
			return nil
		end
		-- same list, read from a student
		list = {}
		local n = C.GetNumSkills()
		local buf = ffi.new("SkillInfo[?]", n)
		n = C.GetPersonSkills3(buf, n, fallbackseed, station)
		for i = 0, n - 1 do
			table.insert(list, { id = ffi.string(buf[i].id), textid = buf[i].textid, descriptionid = buf[i].descriptionid })
		end
	end
	skillCatalog = list
	return list
end

-- skill id -> value (0 to 15) of a student
local function studentSkills(station, seed)
	local values = {}
	local n = C.GetNumSkills()
	local buf = ffi.new("SkillInfo[?]", n)
	n = C.GetPersonSkills3(buf, n, seed, station)
	for i = 0, n - 1 do
		values[ffi.string(buf[i].id)] = buf[i].value
	end
	return values
end

-- skill id -> value of the teacher (entity: the game's skill table only gives text ids)
local function teacherSkills(catalog, skilltable)
	local byTextId = {}
	for _, skill in ipairs(skilltable or {}) do
		byTextId[skill.textid] = skill.value
	end
	local values = {}
	for _, skill in ipairs(catalog) do
		values[skill.id] = byTextId[skill.textid] or 0
	end
	return values
end

-- Value of the displayed skill: one skill, or the average of the skills taught.
local function displayedValue(catalog, values)
	if crewSkill ~= "trained" then
		return values[crewSkill] or 0
	end
	local sum, count = 0, 0
	for _, skill in ipairs(catalog) do
		if skill.id ~= "morale" then
			sum = sum + (values[skill.id] or 0)
			count = count + 1
		end
	end
	return (count > 0) and (sum / count) or 0
end

-- Can a student still progress in this skill? (below the teacher; morale: below 15, see md/arck_training.xml)
-- Without a teacher (teachervalues = nil), no level is reached yet: nothing is shown as "max".
local function canProgress(skillid, value, teachervalues)
	if skillid == "morale" then
		return value < 15
	end
	return teachervalues == nil or value < (teachervalues[skillid] or 0)
end

-- Skill rows under an extended person row, as the game's crew rows: the displayed skill(s) in bold with bright stars,
-- the others grey with dark stars (the game's relevant / irrelevant skills); for a student, "max" after the skills
-- where no more progress is possible.
local function addSkillRows(rowgroup, catalog, values, teachervalues, isstudent)
	for _, skill in ipairs(catalog) do
		local value = values[skill.id] or 0
		local highlighted = (crewSkill == skill.id) or ((crewSkill == "trained") and (skill.id ~= "morale"))
		local useful = (not isstudent) or canProgress(skill.id, value, teachervalues)
		local mouseovertext = ReadText(1013, skill.descriptionid)
		if not useful then
			mouseovertext = mouseovertext .. "\n\n" .. ReadText(TEXT_PAGE, (skill.id == "morale") and 44 or 43)
		end
		local row = rowgroup:addRow(false, { bgColor = Color["row_background_unselectable"] })
		row[2]:setColSpan(3):createText(ReadText(1013, skill.textid), {
			font = highlighted and Helper.standardFontBold or nil,
			color = highlighted and Color["text_normal"] or Color["text_inactive"],
			mouseOverText = mouseovertext,
		})
		row[5]:createText(useful and "" or ReadText(TEXT_PAGE, 51),
			{ halign = "right", color = Color["text_inactive"], mouseOverText = mouseovertext })
		row[6]:setColSpan(2):createText(Helper.displaySkill(value, highlighted), {
			halign = "right",
			color = highlighted and Color["text_skills"] or Color["text_skills_irrelevant"],
			mouseOverText = mouseovertext,
		})
	end
end

-- Header row, then a row group; person rows have a +/- button (game's extended info) and the row data of the game's
-- crew rows, so that a right click opens the game's context menu of the person.
local function addHeader(inputtable, text)
	local row = inputtable:addRow(false, Helper.headerRowProperties)
	row[1]:setColSpan(7):createText(text, Helper.headerRowCenteredProperties)
	return inputtable:addRowGroup({})
end

-- person = { name, status (on their way: short text, then the row is greyed out), statustip, value (displayed skill),
--           useful (can progress), mouseovertext }
local function addPersonRow(menu, rowgroup, rowdata, extendid, instance, person)
	local row = rowgroup:addRow(rowdata, {})
	row[1]:createButton({ height = Helper.standardTextHeight }):setText(function ()
		return menu.isInfoExtended(extendid, instance) and "-" or "+"
	end, { halign = "center" })
	row[1].handlers.onClick = function () return menu.buttonExtendInfo(extendid, instance) end
	row[2]:setColSpan(3):createText(person.name,
		{ color = person.status and Color["text_inactive"] or nil, mouseOverText = person.statustip })
	-- column 5: status (on their way) or "max" (no more progress in the displayed skill)
	local maxed = (not person.status) and (person.useful == false)
	row[5]:createText(person.status or (maxed and ReadText(TEXT_PAGE, 51)) or "", {
		halign = "right",
		color = Color["text_inactive"],
		mouseOverText = person.statustip or (maxed and person.mouseovertext) or nil,
	})
	if person.value then
		row[6]:setColSpan(2):createText(Helper.displaySkill(person.value), {
			halign = "right",
			color = person.status and Color["text_inactive"] or Color["text_skills"],
			mouseOverText = person.statustip or person.mouseovertext,
		})
	end
	return menu.isInfoExtended(extendid, instance)
end

-- Sort button as the game's ("Full Crew List"): first click sorts, second click reverses.
local function addSortButton(row, col, colspan, text, sorttype, station)
	local buttonheight = Helper.scaleY(Helper.sortButtonHeight)
	local arrowwidth = buttonheight * 3 / 4
	local active = (crewSort == sorttype) or (crewSort == sorttype .. "_inv")
	local icon = (crewSort == sorttype .. "_inv") and "table_arrow_inv_up" or "table_arrow_inv_down"
	row[col]:setColSpan(colspan):createButton({ height = Helper.sortButtonHeight }):setText(text):setIcon(icon, {
		scaling = false,
		width = arrowwidth,
		height = arrowwidth,
		x = row[col]:getColSpanWidth() - arrowwidth,
		y = (buttonheight - arrowwidth) / 2,
		color = active and Color["icon_normal"] or Color["icon_hidden"],
	})
	row[col].handlers.onClick = function ()
		crewSort = (crewSort == sorttype) and (sorttype .. "_inv") or sorttype
		refreshCrewTab(station)
	end
end

local function sortStudents(students)
	table.sort(students, function (a, b)
		if (crewSort == "skill") or (crewSort == "skill_inv") then
			if a.value ~= b.value then
				if crewSort == "skill" then
					return a.value > b.value
				end
				return a.value < b.value
			end
		elseif crewSort == "name_inv" then
			return a.name > b.name
		end
		return a.name < b.name
	end)
end

local function addTrainingSection(menu, inputtable, station, instance, teacher)
	local stationkey = key(station)
	local luastation = ConvertStringToLuaID(tostring(ConvertStringTo64Bit(tostring(station))))
	local students = listStudents(station)
	local catalog = getSkillCatalog(students[1] and students[1].seed, station)
	if catalog and (crewSkill ~= "trained") then
		local known = false
		for _, skill in ipairs(catalog) do
			known = known or (skill.id == crewSkill)
		end
		if not known then
			crewSkill = "trained"
		end
	end

	-- section "Training": sort and displayed skill
	local rowgroup = addHeader(inputtable, ReadText(TEXT_PAGE, 102))
	local row
	if catalog then
		-- sort (students) and displayed skill (teacher and students), as the game's "Full Crew List"
		row = rowgroup:addRow(true, {})
		row[1]:setColSpan(3):createText(ReadText(1001, 2906) .. ReadText(1001, 120))	-- Sort by:
		addSortButton(row, 4, 2, ReadText(1001, 2809), "name", station)	-- Name
		addSortButton(row, 6, 2, ReadText(1001, 9124), "skill", station)	-- Skill

		local options = { { id = "trained", text = ReadText(TEXT_PAGE, 42), icon = "", displayremoveoption = false } }
		for _, skill in ipairs(catalog) do
			table.insert(options, { id = skill.id, text = ReadText(1013, skill.textid), icon = "", displayremoveoption = false })
		end
		row = rowgroup:addRow(true, {})
		row[1]:setColSpan(3):createText(ReadText(TEXT_PAGE, 41) .. ReadText(1001, 120))	-- Displayed skill:
		row[4]:setColSpan(4):createDropDown(options, { startOption = crewSkill, height = Helper.standardTextHeight })
			:setTextProperties({ halign = "center" })
		row[4].handlers.onDropDownActivated = function () menu.noupdate = true end
		row[4].handlers.onDropDownConfirmed = function (_, id)
			menu.noupdate = false
			if crewSkill ~= id then
				crewSkill = id
				refreshCrewTab(station)
			end
		end
	end

	-- teacher: own section, like the game's individual trainee; former teachers still on board (leaving) below
	local teachervalues
	local teacheronboard = (teacher ~= nil) and isOnBoard(teacher, station)
	local leaving = {}
	for _, entity in ipairs(teachersOnBoard(station)) do
		if key(entity) ~= key(teacher) then
			table.insert(leaving, entity)
		end
	end
	do
		local female = teacher and GetComponentData(teacher, "isfemale")
		rowgroup = addHeader(inputtable, ReadText(TEXT_PAGE, female and 22 or 21))
		if teacher then
			local name, skilltable = GetComponentData(teacher, "name", "skills")
			teachervalues = catalog and teacherSkills(catalog, skilltable)
			local person = { name = name }
			if not teacheronboard then
				person.status = ReadText(TEXT_PAGE, 46)
				person.statustip = ReadText(1026, 3247)	-- This person is still in transit.
			end
			if teachervalues then
				person.value = displayedValue(catalog, teachervalues)
				person.mouseovertext = ReadText(TEXT_PAGE, 45)
			end
			local added = addPersonRow(menu, rowgroup, { "info_crewnpc", teacher, station }, "arck_teacher", instance, person)
			if added and catalog then
				addSkillRows(rowgroup, catalog, teachervalues, nil, false)
			end
		elseif #leaving == 0 then
			row = rowgroup:addRow(false, {})
			row[2]:setColSpan(6):createText("-")
		end
		for _, entity in ipairs(leaving) do
			local name, skilltable = GetComponentData(entity, "name", "skills")
			local person = { name = name, status = ReadText(TEXT_PAGE, 47), statustip = ReadText(TEXT_PAGE, 48) }
			local values = catalog and teacherSkills(catalog, skilltable)
			if values then
				person.value = displayedValue(catalog, values)
			end
			local extendid = "arck_teacher_" .. tostring(entity)
			if addPersonRow(menu, rowgroup, { "info_crewnpc", entity, station }, extendid, instance, person) and catalog then
				addSkillRows(rowgroup, catalog, values, nil, false)
			end
		end
	end

	-- students and session
	local onboard = 0
	for _, student in ipairs(students) do
		if student.arrived then
			onboard = onboard + 1
		end
		if catalog then
			student.values = studentSkills(station, student.seed)
			student.value = displayedValue(catalog, student.values)
			-- can still progress in the displayed skill (in at least one skill taught, for the average)
			if crewSkill == "trained" then
				student.useful = false
				for _, skill in ipairs(catalog) do
					if skill.id ~= "morale" then
						student.useful = student.useful or canProgress(skill.id, student.values[skill.id] or 0, teachervalues)
					end
				end
			else
				student.useful = canProgress(crewSkill, student.values[crewSkill] or 0, teachervalues)
			end
		else
			student.value = 0
		end
	end
	sortStudents(students)

	-- students
	local arriving = #students - onboard
	local count = onboard .. " / " .. maxStudents .. ((arriving > 0) and (" (+" .. arriving .. ")") or "")
	rowgroup = addHeader(inputtable, ReadText(TEXT_PAGE, 3) .. " " .. count)
	for _, student in ipairs(students) do
		local extendid = "arck_student_" .. tostring(student.seed)
		local person = { name = student.name }
		if student.leaving then
			person.status = ReadText(TEXT_PAGE, 47)
			person.statustip = ReadText(TEXT_PAGE, 48)
		elseif not student.arrived then
			person.status = ReadText(TEXT_PAGE, 46)
			person.statustip = ReadText(1026, 3247)	-- This person is still in transit.
		end
		if catalog then
			person.value = student.value
			person.useful = student.useful
			person.mouseovertext = (not student.useful) and ReadText(TEXT_PAGE, ((crewSkill == "morale") and 44) or 43) or nil
		end
		local added = addPersonRow(menu, rowgroup, { "info_crewperson", student.seed, station }, extendid, instance, person)
		if added and catalog then
			addSkillRows(rowgroup, catalog, student.values, teachervalues, true)
		end
	end

	-- session
	rowgroup = addHeader(inputtable, ReadText(TEXT_PAGE, 50))
	local session = sessions[stationkey]
	if session then
		row = rowgroup:addRow(false, {})
		row[1]:setColSpan(4):createText(ReadText(TEXT_PAGE, 54))
		row[5]:setColSpan(3):createText(function ()
			local left = session.endtime - C.GetCurrentGameTime()
			return ConvertTimeString((left > 0) and left or 0, "%h:%M:%S")
		end, { halign = "right" })
		row = rowgroup:addRow(false, {})
		row[1]:setColSpan(4):createText(ReadText(TEXT_PAGE, 55))
		row[5]:setColSpan(3):createText(session.done .. " / " .. session.total, { halign = "right" })

		row = rowgroup:addRow(true, {})
		row[1]:setColSpan(7):createButton({ height = Helper.standardTextHeight })
			:setText(ReadText(TEXT_PAGE, 56), { halign = "center" })
		row[1].handlers.onClick = function ()
			DebugError("[ArckTraining] UI: cancel session on " .. tostring(stationkey))
			AddUITriggeredEvent("ArckTraining", "cancel", luastation)
		end
	else
		local chosen = cycles[stationkey] or 1
		local options = {}
		for c = 1, MAX_CYCLES do
			local minutes = c * cycleMinutes
			local text = (minutes < 60) and (minutes .. " " .. ReadText(1001, 103))	-- min
				or string.format("%d %s %02d", math.floor(minutes / 60), ReadText(1001, 102), minutes % 60)	-- h
			table.insert(options, { id = tostring(c), text = text, icon = "", displayremoveoption = false })
		end
		row = rowgroup:addRow(true, {})
		row[1]:setColSpan(4):createText(ReadText(1001, 3813))
		row[5]:setColSpan(3):createDropDown(options, { startOption = tostring(chosen), height = Helper.standardTextHeight })
			:setTextProperties({ halign = "center" })
		row[5].handlers.onDropDownActivated = function () menu.noupdate = true end
		row[5].handlers.onDropDownConfirmed = function (_, id)
			menu.noupdate = false
			cycles[stationkey] = tonumber(id) or 1
			refreshCrewTab(station)
		end

		local cost = (TEACHER_COST + STUDENT_COST * onboard) * chosen
		row = rowgroup:addRow(false, {})
		row[1]:setColSpan(4):createText(ReadText(TEXT_PAGE, 57))
		local costtext = ConvertMoneyString(cost, false, true, nil, true) .. " " .. ReadText(1001, 101)
		row[5]:setColSpan(3):createText(costtext, { halign = "right" })

		local mouseovertext = ""
		if not teacher then
			mouseovertext = ReadText(TEXT_PAGE, 58)
		elseif not teacheronboard then
			mouseovertext = ReadText(TEXT_PAGE, 49)
		elseif onboard < 1 then
			mouseovertext = ReadText(TEXT_PAGE, 59)
		elseif GetPlayerMoney() < cost then
			mouseovertext = ReadText(1001, 8014)
		end
		row = rowgroup:addRow(true, {})
		row[1]:setColSpan(7)
			:createButton({ height = Helper.standardTextHeight, active = mouseovertext == "", mouseOverText = mouseovertext })
			:setText(ReadText(TEXT_PAGE, 60), { halign = "center" })
		row[1].handlers.onClick = function ()
			DebugError("[ArckTraining] UI: start session of " .. chosen .. " cycles on " .. tostring(stationkey))
			AddUITriggeredEvent("ArckTraining", "start_" .. chosen, luastation)
		end
	end
end

local function hookCrewTab(menu)
	local original = menu.setupCrewInfoSubmenuRows
	menu.setupCrewInfoSubmenuRows = function (mode, inputtable, inputobject, instance, ...)
		if not (mode == "station" and isEquipped(inputobject) and GetComponentData(inputobject, "isplayerowned")) then
			-- tail call: see RESTRICTED CALLS at the top of the file
			return original(mode, inputtable, inputobject, instance, ...)
		end
		-- the teacher (and former teachers leaving) have their own section: hide them from the game's "Player Employees
		-- On Board" (list from the global GetNPCs, replaced while the game's function runs)
		local teacher = findTeacher(inputobject)
		local hidden = {}
		for _, entity in ipairs(teachersOnBoard(inputobject)) do
			hidden[key(entity)] = true
		end
		if teacher then
			hidden[key(teacher)] = true
		end
		local getnpcs = GetNPCs
		if next(hidden) then
			local ok = pcall(function ()
				GetNPCs = function (object, ...)
					local list = getnpcs(object, ...)
					if type(list) == "table" and key(object) == key(inputobject) then
						for i = #list, 1, -1 do
							if hidden[key(list[i])] then
								table.remove(list, i)
							end
						end
					end
					return list
				end
			end)
			if not ok then
				DebugError("[ArckTraining] crew tab: GetNPCs cannot be replaced, teacher also listed as employee")
			end
		end
		local ok, result = pcall(original, mode, inputtable, inputobject, instance, ...)
		GetNPCs = getnpcs
		if not ok then
			error(result, 0)
		end
		local ok2, err = pcall(addTrainingSection, menu, inputtable, inputobject, instance, teacher)
		if not ok2 then
			DebugError("[ArckTraining] crew tab: " .. tostring(err))
		end
		return result
	end
end

-- ---------------------------------------------------------------------------------------------------------------
-- 5. Crew transfer between a ship and an equipped station
-- The game's crew transfer handles stations only for its group trainees, when C.CanControllableHaveAnyTrainees is true
-- (engine rule: the station already has a game trainee). For an equipped station, the mod:
-- - activates the "Crew Transfer" action of the interact menu (InteractMenu, menu.insertInteractionContent);
-- - after menu.initCrewTransferData, opens the trainee columns (crew.right.canhavetrainees) and lists the students on
--   the station side of every row (service crew, marines, unassigned), each in the tier of that role: a student can
--   go back to any of these roles. Choosing a student in one row (menu.movePerson) removes them from the other rows,
--   cancelling (menu.unmovePerson) puts them back; the game refreshes the context after each change on a station
--   (menu.checkForNewCaptains), which rebuilds the sliders with the new amounts;
-- - shows "<students> / maxStudents" as the station total instead of the station's people capacity;
-- - titles the station column "Students" instead of "Group Trainees" (ReadText replaced while the context is built);
-- - replaces menu.performCrewExchange (check and confirmation): instead of C.PerformCrewExchange2, one
--   C.AssignHiredActor per person, as "Work somewhere else" does: ship -> station as student, station -> ship in the
--   role of the row the student was chosen in. Refused while a session runs or beyond maxStudents (reasons shown by
--   menu.hireReasonLookup).

local REASON_LOCKED = "arck_training_locked"
local REASON_FULL = "arck_training_full"

local function transferStation(menu)
	local data = menu.contextMenuData
	local crew = data and data.crew
	if crew and crew.right and crew.right.isstation and crew.right.isplayerowned and isEquipped(data.rightShip) then
		return ConvertIDTo64Bit(data.rightShip)
	end
end

-- Tier index of a student in a row: by the student's tier in that role; the unassigned row has a single tier.
local function studentTier(roleentry, seed, station)
	if roleentry.id == "unassigned" then
		return 1
	end
	local tier = C.GetPersonTier(seed, roleentry.id, station)
	for j, tierentry in ipairs(roleentry.tiers) do
		if tierentry.skilllevel == tier then
			return j
		end
	end
end

-- crew.arckPlacements: seed -> { { i = row, j = tier, entry = person entry of that row }, ... }
-- crew.arckRoles: seed -> role of the row the student was chosen in (to the ship)
local function addStudentsToTransfer(menu, station)
	local crew = menu.contextMenuData.crew
	-- the station side lists the students only: only they can be moved by the mod
	for _, roleentry in ipairs(crew) do
		for _, tierentry in ipairs(roleentry.tiers) do
			tierentry.right.persons = {}
			tierentry.right.amount = 0
		end
	end
	local students = listStudents(station)
	-- Station total: the game shows "<people on board> / <people capacity of the station>" (C.GetPeopleCapacity);
	-- replaced by "<students> / maxStudents" (red beyond it, menu.crewTransferTotalColor).
	crew.right.total = #students
	crew.right.capacity = maxStudents
	crew.arckPlacements = {}
	crew.arckRoles = {}
	for _, student in ipairs(students) do
		local arrived = student.arrived and not student.leaving
		local placements = {}
		for i, roleentry in ipairs(crew) do
			local j = studentTier(roleentry, student.seed, station)
			if j then
				local role = (roleentry.id ~= "unassigned") and roleentry.id or nil
				local skill = math.floor(C.GetPersonCombinedSkill(station, student.seed, role, nil) * 15 / 100)
				local entry = { seed = student.seed, name = student.name, skill = skill, arrived = arrived }
				local right = roleentry.tiers[j].right
				table.insert(right.persons, entry)
				if arrived then
					right.amount = right.amount + 1
				end
				table.insert(placements, { i = i, j = j, entry = entry })
			end
		end
		crew.arckPlacements[student.seed] = placements
	end
	for _, roleentry in ipairs(crew) do
		for _, tierentry in ipairs(roleentry.tiers) do
			table.sort(tierentry.right.persons, menu.crewTransferSorter)
		end
	end
end

-- A student chosen in row i (claimed) leaves the other rows; unclaimed, they come back.
local function setStudentClaim(menu, seed, i, claimed)
	local crew = menu.contextMenuData.crew
	crew.arckRoles[seed] = claimed and crew[i].id or nil
	for _, placement in ipairs(crew.arckPlacements[seed] or {}) do
		if placement.i ~= i then
			local right = crew[placement.i].tiers[placement.j].right
			if claimed then
				for k, entry in ipairs(right.persons) do
					if entry == placement.entry then
						table.remove(right.persons, k)
						break
					end
				end
			else
				table.insert(right.persons, placement.entry)
				table.sort(right.persons, menu.crewTransferSorter)
			end
			if placement.entry.arrived then
				right.amount = right.amount + (claimed and -1 or 1)
			end
		end
	end
end

local function hasArrivedPerson(persons)
	for _, person in ipairs(persons) do
		if person.arrived then
			return true
		end
	end
	return false
end

local function hookStudentMoves(menu)
	local originalmove = menu.movePerson
	menu.movePerson = function (origin, i, j, person, ...)
		local crew = menu.contextMenuData.crew
		if not (crew and crew.arckStation and (origin == "right")) then
			return originalmove(origin, i, j, person, ...)
		end
		local right = crew[i].tiers[j].right
		-- the slider of a row keeps its maximum until the next refresh: nobody left to move once others are claimed
		if (not person) and (not hasArrivedPerson(right.persons)) then
			return
		end
		originalmove(origin, i, j, person, ...)
		setStudentClaim(menu, right.moved[#right.moved].seed, i, true)
	end

	local originalunmove = menu.unmovePerson
	menu.unmovePerson = function (origin, i, j, ...)
		local crew = menu.contextMenuData.crew
		if not (crew and crew.arckStation and (origin == "right")) then
			return originalunmove(origin, i, j, ...)
		end
		local right = crew[i].tiers[j].right
		originalunmove(origin, i, j, ...)
		-- the game puts the person back at the end of the row's list
		setStudentClaim(menu, right.persons[#right.persons].seed, i, false)
	end
end

local function hookCrewTransfer(menu)
	hookStudentMoves(menu)
	local originalinit = menu.initCrewTransferData
	menu.initCrewTransferData = function (...)
		originalinit(...)
		local station = transferStation(menu)
		if station then
			local ok, err = pcall(function ()
				menu.contextMenuData.crew.right.canhavetrainees = true
				menu.contextMenuData.crew.arckStation = station
				addStudentsToTransfer(menu, station)
			end)
			if not ok then
				DebugError("[ArckTraining] crew transfer: " .. tostring(err))
			end
		end
	end

	local originalcreate = menu.createCrewTransferContext
	menu.createCrewTransferContext = function (frame, ...)
		if not (menu.contextMenuData.crew and menu.contextMenuData.crew.arckStation) then
			-- tail call: see RESTRICTED CALLS at the top of the file
			return originalcreate(frame, ...)
		end
		local readtext = ReadText
		pcall(function ()
			ReadText = function (page, id, ...)
				if (page == 20208) and (id == 20503) then	-- Group Trainees
					return readtext(TEXT_PAGE, 3)
				end
				return readtext(page, id, ...)
			end
		end)
		local ok, result = pcall(originalcreate, frame, ...)
		ReadText = readtext
		if not ok then
			error(result, 0)
		end
		return result
	end

	local originalperform = menu.performCrewExchange
	menu.performCrewExchange = function (checkonly, ...)
		local crew = menu.contextMenuData.crew
		local station = crew and crew.arckStation
		if not station then
			return originalperform(checkonly, ...)
		end
		local ship = ConvertIDTo64Bit(menu.contextMenuData.leftShip)
		local tostation, toship = {}, {}
		for seed in pairs(crew.left.transferList) do
			table.insert(tostation, seed)
		end
		for seed in pairs(crew.right.transferList) do
			table.insert(toship, seed)
		end
		if (#tostation + #toship) == 0 then
			return false, "invalid"
		end
		if inSession(station) then
			return false, REASON_LOCKED
		end
		if countStudents(station, true) - #toship + #tostation > maxStudents then
			return false, REASON_FULL
		end
		for _, seed in ipairs(tostation) do
			local actor = { personcontrollable = ship, personseed = seed }
			local reason = ffi.string(C.AssignHiredActor(actor, station, nil, STUDENT_ROLE, true))
			if reason ~= "" then
				return false, reason
			end
		end
		for _, seed in ipairs(toship) do
			local actor = { personcontrollable = station, personseed = seed }
			local reason = ffi.string(C.AssignHiredActor(actor, ship, nil, crew.arckRoles[seed] or "marine", true))
			if reason ~= "" then
				return false, reason
			end
		end
		if checkonly then
			return true, ""
		end
		for _, seed in ipairs(tostation) do
			C.AssignHiredActor({ personcontrollable = ship, personseed = seed }, station, nil, STUDENT_ROLE, false)
		end
		local roles = {}
		for _, seed in ipairs(toship) do
			local role = crew.arckRoles[seed] or "marine"
			C.AssignHiredActor({ personcontrollable = station, personseed = seed }, ship, nil, role, false)
			table.insert(roles, role)
		end
		DebugError("[ArckTraining] crew transfer: " .. #tostation .. " to station " .. tostring(key(station))
			.. " as students, " .. #toship .. " to ship " .. tostring(key(ship)) .. " (" .. table.concat(roles, ", ") .. ")")
		return true, ""
	end

	local originallookup = menu.hireReasonLookup
	menu.hireReasonLookup = function (reason, ...)
		if reason == REASON_LOCKED then
			return TEXT_LOCKED
		elseif reason == REASON_FULL then
			return textFull()
		end
		return originallookup(reason, ...)
	end
end

-- Interact menu: "Crew Transfer" towards an equipped station of the player, greyed out by the game when the station
-- has a manager and no game trainee.
local function hookInteractMenu(menu)
	local original = menu.insertInteractionContent
	menu.insertInteractionContent = function (section, entry, ...)
		if type(entry) == "table" and entry.type == "crewtransfer" and entry.active == false then
			local ok, station = pcall(function () return menu.componentSlot and menu.componentSlot.component end)
			if ok and station and isEquipped(station)
				and GetComponentData(ConvertStringTo64Bit(tostring(station)), "isplayerowned") then
				entry.active = true
				entry.mouseOverText = ""
			end
		end
		return original(section, entry, ...)
	end
end

-- Installed once; retried when a station is reported equipped (the interact menu may load after this file).
local interactHooked = false
local function installInteractHook(context)
	if interactHooked then
		return
	end
	local interactmenu = findMenu("InteractMenu")
	if interactmenu and type(interactmenu.insertInteractionContent) == "function" then
		hookInteractMenu(interactmenu)
		interactHooked = true
		DebugError("[ArckTraining] " .. context .. ", InteractMenu hook installed")
	else
		DebugError("[ArckTraining] " .. context
			.. ", InteractMenu.insertInteractionContent not found: crew transfer not opened yet")
	end
end

-- ---------------------------------------------------------------------------------------------------------------
-- 6. Station planner: at most MAX_MODULES training module per station
-- The game's limited modules (ware tag "limited") are limited for the whole player empire, not per station: the tag is
-- not used. Instead:
-- - menu.refreshPlan (after any change of the plan: module added or copied, plan loaded...): modules beyond the limit
--   add a critical error, shown by the game, which then refuses to confirm the plan (menu.confirmModuleChangesActive);
-- - menu.displayModules (list of modules): while it runs, the module is reported as limited, so that the game shows the
--   amount left and greys the module out, with its own tooltip. Only for the tab of the module: the venture tab calls
--   restricted functions.

local function hookStationPlanner(menu)
	local originalrefresh = menu.refreshPlan
	menu.refreshPlan = function (...)
		originalrefresh(...)
		-- loadout editing: the game keeps the previous plan and errors
		if menu.loadoutMode then
			return
		end
		local count = 0
		for _, entry in ipairs(menu.constructionplan) do
			if entry.macro == MODULE_MACRO then
				count = count + 1
			end
		end
		menu.usedLimitedModules[MODULE_MACRO] = count
		if count > MAX_MODULES then
			table.insert(menu.criticalerrors, ReadText(TEXT_PAGE, 104))
		end
	end

	local originaldisplay = menu.displayModules
	menu.displayModules = function (...)
		if menu.loadoutMode or (menu.modulesMode ~= "moduletypes_welfare") then
			-- tail call: see RESTRICTED CALLS at the top of the file
			return originaldisplay(...)
		end
		local getwaredata, getlimitedamount = GetWareData, Helper.getLimitedWareAmount
		pcall(function ()
			GetWareData = function (ware, property, ...)
				if (ware == MODULE_WARE) and (property == "islimited") then
					return true
				end
				return getwaredata(ware, property, ...)
			end
			Helper.getLimitedWareAmount = function (ware)
				return (ware == MODULE_WARE) and MAX_MODULES or getlimitedamount(ware)
			end
		end)
		local ok, err = pcall(originaldisplay, ...)
		GetWareData = getwaredata
		Helper.getLimitedWareAmount = getlimitedamount
		if not ok then
			error(err, 0)
		end
	end
end

-- ---------------------------------------------------------------------------------------------------------------
-- Events from the MD

local function onEquipped(_, station)
	installInteractHook("Station equipped")
	station = ConvertIDTo64Bit(station)
	equipped[key(station)] = true
	local name, idcode = GetComponentData(station, "name", "idcode")
	DebugError("[ArckTraining] Lua: equipped " .. tostring(name) .. " " .. tostring(idcode)
		.. " (" .. tostring(key(station)) .. ")")
	refreshCrewTab(station)
end

local function onUnequipped(_, station)
	equipped[key(station)] = nil
	sessions[key(station)] = nil
	DebugError("[ArckTraining] Lua: no longer equipped " .. tostring(key(station)))
	refreshCrewTab(station)
end

local function onState(_, station)
	stateStation = ConvertIDTo64Bit(station)
end

local function onTeacher(_, teacher)
	if not stateStation then
		DebugError("[ArckTraining] Lua: teacher without station: " .. tostring(teacher))
		return
	end
	teachers[key(stateStation)] = (teacher ~= nil and teacher ~= "none") and ConvertIDTo64Bit(teacher) or false
end

local function onStateData(_, data)
	if not stateStation then
		DebugError("[ArckTraining] Lua: state data without station: " .. tostring(data))
		return
	end
	local station = stateStation
	stateStation = nil
	local endtime, done, total = string.match(tostring(data), "^running;([^;]+);([^;]+);([^;]+)$")
	if endtime then
		sessions[key(station)] = {
			station = station, endtime = tonumber(endtime) or 0, done = tonumber(done) or 0, total = tonumber(total) or 0,
		}
	else
		sessions[key(station)] = nil
	end
	DebugError("[ArckTraining] Lua: state of " .. tostring(key(station)) .. " = " .. tostring(data)
		.. ", teacher " .. tostring(teachers[key(station)]))
	refreshCrewTab(station)
end

local function onSettings(_, data)
	local minutes, students = string.match(tostring(data), "^(%d+);(%d+)$")
	if not minutes then
		DebugError("[ArckTraining] Lua: invalid settings: " .. tostring(data))
		return
	end
	cycleMinutes, maxStudents = tonumber(minutes), tonumber(students)
end

local function init()
	RegisterEvent("arckTrainingEquipped", onEquipped)
	RegisterEvent("arckTrainingUnequipped", onUnequipped)
	RegisterEvent("arckTrainingState", onState)
	RegisterEvent("arckTrainingTeacher", onTeacher)
	RegisterEvent("arckTrainingStateData", onStateData)
	RegisterEvent("arckTrainingSettings", onSettings)
	local menu = findMenu("MapMenu")
	local needed = {
		"createHireContext", "buttonHire", "hireReasonLookup", "createInfoContext", "infoSubmenuFireNPC",
		"closeContextMenu", "setupCrewInfoSubmenuRows", "initCrewTransferData", "createCrewTransferContext",
		"performCrewExchange", "crewTransferSorter", "movePerson", "unmovePerson",
	}
	local missing = {}
	for _, name in ipairs(needed) do
		if menu and type(menu[name]) ~= "function" then
			table.insert(missing, name)
		end
	end
	if menu and #missing == 0 then
		hookHireContext(menu)
		hookInfoContext(menu)
		hookCrewTab(menu)
		hookCrewTransfer(menu)
		DebugError("[ArckTraining] Lua loaded, MapMenu hooks installed")
	elseif menu then
		DebugError("[ArckTraining] Lua loaded, MapMenu functions not found (" .. table.concat(missing, ", ") .. "): no hook")
	else
		DebugError("[ArckTraining] Lua loaded, MapMenu not found: no hook")
	end
	installInteractHook("Lua loaded")

	local planner = findMenu("StationConfigurationMenu")
	if planner and type(planner.refreshPlan) == "function" and type(planner.displayModules) == "function" then
		hookStationPlanner(planner)
		DebugError("[ArckTraining] Lua loaded, StationConfigurationMenu hooks installed")
	else
		DebugError("[ArckTraining] Lua loaded, StationConfigurationMenu functions not found: modules per station not limited")
	end
end

init()
