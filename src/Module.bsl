#Region Public

// Plan a single mailbox page. Save NextCursor only together with the accepted events.
//
// Parameters:
//  PageEvents - Array - Ordered structures with EventKey, DocKey and CursorToken.
//  KnownEvents - Map - Previously committed event keys mapped to document keys.
//  StartCursor - String - Position immediately before this page.
//
// Returns:
//  Structure - Accepted entries, skipped count, next cursor and issue code.
Function PlanPage(Val PageEvents, Val KnownEvents, Val StartCursor) Export
	Plan = New Structure("Accepted, Skipped, NextCursor, Issue", New Array, 0, StartCursor, "");
	PageKeys = New Map;
	For Each Entry In PageEvents Do
		If IsBlankString(Entry.EventKey) Or IsBlankString(Entry.DocKey) Or IsBlankString(Entry.CursorToken) Then
			Plan.Issue = "IncompleteEvent";
			Break;
		EndIf;

		KnownDoc = PageKeys.Get(Entry.EventKey);
		If KnownDoc = Undefined Then
			KnownDoc = KnownEvents.Get(Entry.EventKey);
		EndIf;
		If KnownDoc = Undefined Then
			PageKeys.Insert(Entry.EventKey, Entry.DocKey);
			Plan.Accepted.Add(Entry);
		ElsIf KnownDoc = Entry.DocKey Then
			Plan.Skipped = Plan.Skipped + 1;
		Else
			Plan.Issue = "ConflictingEvent";
			Break;
		EndIf;
		Plan.NextCursor = Entry.CursorToken;
	EndDo;
	Return Plan;
EndFunction

// Run the embedded examples. A failed assertion raises an exception.
//
// Returns:
//  Number - Number of successful assertions.
Function RunTests() Export
	Known = New Map;
	Known.Insert("e1", "doc1");
	Batch = New Array;
	EmptyPlan = PlanPage(Batch, Known, "c0");
	Passed = CheckThat(EmptyPlan.NextCursor = "c0" And EmptyPlan.Accepted.Count() = 0, "Empty page");

	Batch.Add(New Structure("EventKey, DocKey, CursorToken", "e1", "doc1", "c1"));
	Batch.Add(New Structure("EventKey, DocKey, CursorToken", "e2", "doc1", "c2"));
	Batch.Add(New Structure("EventKey, DocKey, CursorToken", "e2", "doc1", "c3"));
	Plan = PlanPage(Batch, Known, "c0");
	Passed = Passed + CheckThat(Plan.Accepted.Count() = 1 And Plan.Accepted[0].EventKey = "e2", "New event");
	Passed = Passed + CheckThat(Plan.Skipped = 2 And Plan.NextCursor = "c3", "Replay");
	Passed = Passed + CheckThat(Known.Count() = 1, "Caller map modified");

	Batch.Add(New Structure("EventKey, DocKey, CursorToken", "e2", "doc2", "c4"));
	Batch.Add(New Structure("EventKey, DocKey, CursorToken", "e5", "doc5", "c5"));
	Plan = PlanPage(Batch, Known, "c0");
	Passed = Passed + CheckThat(Plan.Issue = "ConflictingEvent" And Plan.NextCursor = "c3", "Unsafe cursor");
	Batch.Clear();
	Batch.Add(New Structure("EventKey, DocKey, CursorToken", "", "doc3", "c1"));
	Plan = PlanPage(Batch, Known, "c0");
	Passed = Passed + CheckThat(Plan.Issue = "IncompleteEvent" And Plan.NextCursor = "c0", "Malformed event");
	Return Passed;
EndFunction

#EndRegion

#Region Private

Function CheckThat(Val IsCorrect, Val FailureMessage)
	If Not IsCorrect Then
		Raise FailureMessage;
	EndIf;
	Return 1;
EndFunction

#EndRegion
