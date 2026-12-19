--Type E
local s,id=GetID()

local ID_SWEEPER=59  --"Decagrammaton Sweeper"
local COUNTER_CC=0x1999    --Contador "Crowd Control"

function s.initial_effect(c)
	--Permite colocar contadores CC en esta carta mientras esta en la zona de monstruos
	c:EnableCounterPermit(COUNTER_CC,LOCATION_MZONE)

	--La activacion y los efectos de esta carta no pueden ser negados por otras cartas
	local n1=Effect.CreateEffect(c)
	n1:SetType(EFFECT_TYPE_FIELD)
	n1:SetCode(EFFECT_CANNOT_INACTIVATE)
	n1:SetRange(LOCATION_MZONE)
	n1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	n1:SetValue(s.nofilter)
	c:RegisterEffect(n1)
	local n2=n1:Clone()
	n2:SetCode(EFFECT_CANNOT_DISEFFECT)
	c:RegisterEffect(n2)

	--Todo el dano que recibas es partido a la mitad (se niega con 2 o mas contadores CC)
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetProperty(EFFECT_FLAG_PLAYER_TARGET+EFFECT_FLAG_CANNOT_DISABLE)
	e1:SetCode(EFFECT_CHANGE_DAMAGE)
	e1:SetRange(LOCATION_MZONE)
	e1:SetTargetRange(1,0)
	e1:SetCondition(s.halfcon)
	e1:SetValue(s.halfval)
	c:RegisterEffect(e1)

	--Una vez por turno: -2000 DEF a los monstruos del oponente, destruir los que lleguen a 0,
	--negar efectos y devolver el ATK a su ATK original
	local e2=Effect.CreateEffect(c)
	e2:SetDescription(aux.Stringid(id,0))
	e2:SetCategory(CATEGORY_DEFCHANGE+CATEGORY_DESTROY+CATEGORY_DISABLE)
	e2:SetType(EFFECT_TYPE_IGNITION)
	e2:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e2:SetRange(LOCATION_MZONE)
	e2:SetCountLimit(1)
	e2:SetTarget(s.sweeptg)
	e2:SetOperation(s.sweepop)
	c:RegisterEffect(e2)

	--Una vez cada 3 turnos (Rapido): si no controlas un "Decagrammaton Sweeper", Invoca todos los posibles
	local e3=Effect.CreateEffect(c)
	e3:SetDescription(aux.Stringid(id,1))
	e3:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e3:SetType(EFFECT_TYPE_QUICK_O)
	e3:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e3:SetCode(EVENT_FREE_CHAIN)
	e3:SetRange(LOCATION_MZONE)
	e3:SetCondition(s.nosweepcon)
	e3:SetCost(s.spcost)
	e3:SetTarget(s.sptg)
	e3:SetOperation(s.spop)
	c:RegisterEffect(e3)

	--Si un efecto del oponente la selecciona: su efecto pasa a colocarle 1 contador CC
	local e4=Effect.CreateEffect(c)
	e4:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e4:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e4:SetCode(EVENT_CHAINING)
	e4:SetRange(LOCATION_MZONE)
	e4:SetCondition(s.tgcon)
	e4:SetOperation(s.tgop)
	c:RegisterEffect(e4)

	--Al final del turno, si tiene 2 o mas contadores CC, remuevelos
	local e5=Effect.CreateEffect(c)
	e5:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e5:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e5:SetCode(EVENT_PHASE+PHASE_END)
	e5:SetRange(LOCATION_MZONE)
	e5:SetCountLimit(1)
	e5:SetCondition(s.rmcon)
	e5:SetOperation(s.rmop)
	c:RegisterEffect(e5)

	--Cuando se le coloque el 2do contador CC: destruir los Sweeper, danos y robo del oponente
	local e6=Effect.CreateEffect(c)
	e6:SetDescription(aux.Stringid(id,2))
	e6:SetCategory(CATEGORY_DESTROY+CATEGORY_DAMAGE+CATEGORY_DRAW)
	e6:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
	e6:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e6:SetCode(EVENT_ADD_COUNTER+COUNTER_CC)
	e6:SetCondition(s.cc2con)
	e6:SetTarget(s.cc2tg)
	e6:SetOperation(s.cc2op)
	c:RegisterEffect(e6)
end
s.listed_names={ID_SWEEPER}
s.counter_place_list={COUNTER_CC}

--No negable: aplica solo a las cadenas de esta carta
function s.nofilter(e,ct)
	local te=Duel.GetChainInfo(ct,CHAININFO_TRIGGERING_EFFECT)
	return te:GetHandler()==e:GetHandler()
end

--Mitad de dano (se niega con 2 o mas contadores CC)
function s.halfcon(e)
	return e:GetHandler():GetCounter(COUNTER_CC)<2
end
function s.halfval(e,re,val,r,rp,rc)
	return math.ceil(val/2)
end

--Barrido: -2000 DEF, destruccion, negacion y ATK original
function s.sweeptg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.IsExistingMatchingCard(Card.IsFaceup,tp,0,LOCATION_MZONE,1,nil) end
	local g=Duel.GetMatchingGroup(Card.IsFaceup,tp,0,LOCATION_MZONE,nil)
	Duel.SetOperationInfo(0,CATEGORY_DEFCHANGE,g,#g,0,-2000)
	Duel.SetOperationInfo(0,CATEGORY_DISABLE,g,#g,0,0)
end
function s.reducedef(c,tc,val)
	local prev=tc:GetDefense()
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_UPDATE_DEFENSE)
	e1:SetValue(-val)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD)
	tc:RegisterEffect(e1)
	--true si su DEF quedo en 0 por este efecto
	return prev>0 and tc:GetDefense()==0
end
function s.stillonfield(c)
	return c:IsFaceup() and c:IsLocation(LOCATION_MZONE)
end
function s.sweepop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local g=Duel.GetMatchingGroup(Card.IsFaceup,tp,0,LOCATION_MZONE,nil)
	g=g:Filter(function(tc) return not tc:IsImmuneToEffect(e) end,nil)
	if #g==0 then return end
	--1) -2000 DEF y destruir los que quedaron en 0
	local dg=Group.CreateGroup()
	for tc in g:Iter() do
		if s.reducedef(c,tc,2000) then dg:AddCard(tc) end
	end
	if #dg>0 then
		Duel.BreakEffect()
		Duel.Destroy(dg,REASON_EFFECT)
	end
	--2) Negar efectos de los que sigan en el campo hasta el final del proximo turno
	local sg=g:Filter(s.stillonfield,nil)
	if #sg==0 then return end
	Duel.BreakEffect()
	for tc in sg:Iter() do
		Duel.NegateRelatedChain(tc,RESET_TURN_SET)
		local e1=Effect.CreateEffect(c)
		e1:SetType(EFFECT_TYPE_SINGLE)
		e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
		e1:SetCode(EFFECT_DISABLE)
		e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END,2)
		tc:RegisterEffect(e1)
		local e2=Effect.CreateEffect(c)
		e2:SetType(EFFECT_TYPE_SINGLE)
		e2:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
		e2:SetCode(EFFECT_DISABLE_EFFECT)
		e2:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END,2)
		tc:RegisterEffect(e2)
		if tc:IsType(TYPE_TRAPMONSTER) then
			local e3=Effect.CreateEffect(c)
			e3:SetType(EFFECT_TYPE_SINGLE)
			e3:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
			e3:SetCode(EFFECT_DISABLE_TRAPMONSTER)
			e3:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END,2)
			tc:RegisterEffect(e3)
		end
	end
	Duel.AdjustInstantly(c)
	--3) Luego, si su ATK es mayor que su ATK original, vuelve a su ATK original
	for tc in sg:Iter() do
		if tc:IsFaceup() and tc:GetAttack()>tc:GetBaseAttack() then
			local e4=Effect.CreateEffect(c)
			e4:SetType(EFFECT_TYPE_SINGLE)
			e4:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
			e4:SetCode(EFFECT_SET_ATTACK_FINAL)
			e4:SetValue(tc:GetBaseAttack())
			e4:SetReset(RESET_EVENT|RESETS_STANDARD)
			tc:RegisterEffect(e4)
		end
	end
end

--"Decagrammaton Sweeper": invocacion masiva (una vez cada 3 turnos)
function s.sweeperonfield(c)
	return c:IsFaceup() and c:IsCode(ID_SWEEPER)
end
function s.nosweepcon(e,tp,eg,ep,ev,re,r,rp)
	return not Duel.IsExistingMatchingCard(s.sweeperonfield,tp,LOCATION_MZONE,0,1,nil)
end
function s.spfilter(c,e,tp)
	return c:IsCode(ID_SWEEPER) and c:IsCanBeSpecialSummoned(e,0,tp,false,false)
end
function s.spcost(e,tp,eg,ep,ev,re,r,rp,chk)
	local c=e:GetHandler()
	--La marca dura 3 End Phases contando el turno actual (se puede volver a usar 3 turnos despues)
	if chk==0 then return c:GetFlagEffect(id)==0 end
	c:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END,0,3)
end
function s.sptg(e,tp,eg,ep,ev,re,r,rp,chk)
	local loc=LOCATION_HAND|LOCATION_DECK|LOCATION_GRAVE
	if chk==0 then
		return Duel.GetLocationCount(tp,LOCATION_MZONE)>0
			and Duel.IsExistingMatchingCard(s.spfilter,tp,loc,0,1,nil,e,tp)
	end
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,loc)
end
function s.spop(e,tp,eg,ep,ev,re,r,rp)
	local ft=Duel.GetLocationCount(tp,LOCATION_MZONE)
	if Duel.IsPlayerAffectedByEffect(tp,CARD_BLUEEYES_SPIRIT) then ft=math.min(ft,1) end
	if ft<=0 then return end
	local g=Duel.GetMatchingGroup(s.spfilter,tp,LOCATION_HAND|LOCATION_DECK|LOCATION_GRAVE,0,nil,e,tp)
	if #g==0 then return end
	if #g>ft then
		Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
		g=g:Select(tp,ft,ft,nil)
	end
	Duel.SpecialSummon(g,0,tp,tp,false,false,POS_FACEUP)
end

--Seleccionada por un efecto del oponente: el efecto pasa a colocar 1 contador CC
function s.tgcon(e,tp,eg,ep,ev,re,r,rp)
	if rp==tp or not re:IsHasProperty(EFFECT_FLAG_CARD_TARGET) then return false end
	local g=Duel.GetChainInfo(ev,CHAININFO_TARGET_CARDS)
	return g and g:IsContains(e:GetHandler())
end
function s.tgop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	Duel.Hint(HINT_CARD,0,id)
	Duel.ChangeChainOperation(ev,function()
		if c:IsFaceup() and c:IsLocation(LOCATION_MZONE) then
			c:AddCounter(COUNTER_CC,1)
		end
	end)
end

--Contadores CC
function s.rmcon(e,tp,eg,ep,ev,re,r,rp)
	return e:GetHandler():GetCounter(COUNTER_CC)>=2
end
function s.rmop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	c:RemoveCounter(tp,COUNTER_CC,c:GetCounter(COUNTER_CC),REASON_EFFECT)
end

--2do contador CC
function s.cc2con(e,tp,eg,ep,ev,re,r,rp)
	local ct=e:GetHandler():GetCounter(COUNTER_CC)
	return ct>=2 and ct-ev<2
end
function s.cc2tg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return true end
	Duel.SetOperationInfo(0,CATEGORY_DESTROY,nil,0,tp,LOCATION_MZONE)
	Duel.SetOperationInfo(0,CATEGORY_DAMAGE,nil,0,tp,0)
	Duel.SetOperationInfo(0,CATEGORY_DRAW,nil,0,1-tp,3)
end
function s.cc2op(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local g=Duel.GetMatchingGroup(s.sweeperonfield,tp,LOCATION_MZONE,0,nil)
	if #g>0 and Duel.Destroy(g,REASON_EFFECT)>0 then
		local atk=0
		for tc in Duel.GetOperatedGroup():Iter() do
			atk=atk+math.max(tc:GetBaseAttack(),0)
		end
		if atk>0 then
			Duel.BreakEffect()
			Duel.Damage(tp,atk*2,REASON_EFFECT)
		end
	end
	Duel.BreakEffect()
	Duel.Draw(1-tp,3,REASON_EFFECT)
	--El oponente puede atacar directamente este turno
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetCode(EFFECT_DIRECT_ATTACK)
	e1:SetTargetRange(LOCATION_MZONE,0)
	e1:SetReset(RESET_PHASE|PHASE_END)
	Duel.RegisterEffect(e1,1-tp)
end
