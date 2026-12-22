import { createHash, randomUUID } from 'node:crypto';
import { NextResponse, type NextRequest } from 'next/server';
import { createAdminClient } from '@/lib/supabase/admin';
import { supportSchema } from '@/lib/validation/auth';
export const runtime = 'nodejs';
export async function POST(request:NextRequest){
  const parsed=supportSchema.safeParse(await request.json().catch(()=>null));
  if(!parsed.success)return NextResponse.json({error:'Enter a valid email and a message between 5 and 2,000 characters.'},{status:400});
  const {email,message,ticketToken}=parsed.data; const admin=createAdminClient();
  if(ticketToken){
    const hash=createHash('sha256').update(ticketToken).digest('hex');
    const {data:ticket,error}=await admin.from('admin_support_tickets').select('id,email,token_expires_at,status').eq('token_hash',hash).maybeSingle();
    if(error||!ticket||ticket.email.toLowerCase()!==email.toLowerCase()||new Date(ticket.token_expires_at).getTime()<Date.now()||ticket.status!=='open')return NextResponse.json({error:'This support session is invalid or expired. Open a new request.'},{status:403});
    const {error:insertError}=await admin.from('admin_support_messages').insert({ticket_id:ticket.id,sender_kind:'visitor',body:message});
    if(insertError)return NextResponse.json({error:'Could not save your message.'},{status:500});
    return NextResponse.json({ok:true});
  }
  const token=randomUUID(); const tokenHash=createHash('sha256').update(token).digest('hex');
  const {data:ticket,error}=await admin.from('admin_support_tickets').insert({email:email.toLowerCase(),token_hash:tokenHash,token_expires_at:new Date(Date.now()+24*60*60*1000).toISOString()}).select('id').single();
  if(error||!ticket)return NextResponse.json({error:'Could not create a support request.'},{status:500});
  const {error:messageError}=await admin.from('admin_support_messages').insert({ticket_id:ticket.id,sender_kind:'visitor',body:message});
  if(messageError)return NextResponse.json({error:'Could not save your message.'},{status:500});
  return NextResponse.json({ok:true,ticketToken:token});
}
